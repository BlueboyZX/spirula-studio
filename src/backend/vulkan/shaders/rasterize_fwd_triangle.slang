// Triangle tile rasterization forward (Vulkan backend), TS-3 port: the
// eval3d skeleton of rasterize_fwd.slang with the triangle fragment from
// the Python-era primitive_opaque_triangle_eval3d.slang (origin/dev-mid2026).
// Deltas from the Python era, all plumbing: projected vertices/vertex
// colours re-derived per fragment from the world row (SCRT carries base
// opacity + braw colour only); the plane normal flipped per pixel toward the ray
// (native eval3d convention) instead of Python's camera-space centroid flip.
// Always renders a normal (RGB_DN), so no kNormal gate; kDistortion last.

#define CudaDeviceExport ForceInline
#include "aabb16.slang"
#include "int64_compat.slang"
#include "screen.slang"
#include "shaders/projection_utils.slang"
#undef CudaDeviceExport

#include "raster_common.slang"
#include "dist_spec.slang"
// projection_utils is pragma-once already parsed above; this adds only the
// triangle device math (map_opaque_triangle, ray_triangle_intersection_uvt,
// evaluate_alpha_opaque_triangle, evaluate_color_opaque_triangle).
#include "shaders/primitive_opaque_triangle.slang"

[SpecializationConstant]
const int kCameraModel = 0;
[SpecializationConstant]
const int kDistType = 0;
[SpecializationConstant]
const int kOutputMedian = 0;
[SpecializationConstant]
const int kOutputScore = 0;

groupshared uint _hit[TILE_AREA];
groupshared uint _done_count;

// Duplicated from rasterize_fwd.slang (separate module: that one carries the
// Gaussian entries). SplatScoreRender plus the world-id lookup.
struct RasterScoreIO {
    float2* score;      // [N] (s^p, update count)
    int* gaussian_ids;  // unused by triangle (non-packed only)
    float* out;         // [I,H,W]
    uint32_t N;
    float exponent;
    float prior;
    uint32_t _pad0;
};

static const int RF_SCORE_N = kOutputScore != 0 ? (int)TILE_AREA : 1;
groupshared float _score[RF_SCORE_N];

// Debug dump arena word layout (uint32 words; contract: engine/EngineTriDump.h
// -- header 8 words, per-ROI entry 10, record 16, per-pixel side block 8).
static const uint TRI_DUMP_HDR = 8;
static const uint TRI_DUMP_ROI = 10;
static const uint TRI_DUMP_REC = 16;
static const uint TRI_DUMP_RT = 8;

[ForceInline]
float _rf_splat_score(RasterScoreIO* io, uint wi) {
    float2 a = io.score[wi];
    return a.y > 0.0f ? pow(a.x, io.exponent) : io.prior;
}

// Triangle fragment: the world vertices (re-derived at load), the hardness
// pair and the three vertex colours (braw colour +/- the ch offsets, clamped
// once per pixel -- the reference colormap ordering, QUAL-5 C4).
struct FragTri {
    float3 verts[3];
    float2 hardness;
    float3 rgbs[3];
};

groupshared FragTri _batch_tri[TILE_AREA];

struct RasterFwdTriangleParams {
    // WorldBuffer members used by the fragment: [N,3] [N,4] [N,3] plus the
    // triangle-only [N, h_stride] hardness and [N, c_stride] ch_coeffs.
    float* means;
    float* quats;
    float* scales;
    float* hardness;
    float* ch_coeffs;
    float* s_screen;  // packed SCRT rows, indexed by the flatten id
    // cameras
    float* viewmats;     // [I, 16] row-major
    float4* intrins;     // [I]
    float* dist_coeffs;  // [I, 8] or null
    uint2* aabb;         // [I*N] packed 2D AABB, aabb16.slang
    int* tile_offsets;   // [I, tile_height, tile_width]
    int* flatten_ids;    // [n_isects]
    // outputs (RGB_DN pixel type; the normal is always written)
    float* out_rgb;
    float* out_depth;
    float* out_normal;
    float* out_T;
    int* out_last_ids;
    float* dist_rgb;
    float* dist_depth;
    float* dist_normal;
    float* out_median;
    RasterScoreIO* score_io;  // kOutputScore only
    uint* out_max_blending;   // QUAL-5 C2: [N] peak-vis bits, or null
    uint* tri_dump;           // card t_a43bf628: debug arena, or null (off)
    uint32_t I;
    uint32_t N;
    uint32_t n_isects;
    uint32_t width;
    uint32_t height;
    uint32_t tile_width;
    uint32_t tile_height;
    uint32_t macro_log2;
    uint32_t out_depth_on;  // 0: nothing reads the depth, out_depth unbound
    uint32_t h_stride;      // floats per splat in hardness
    uint32_t c_stride;      // floats per splat in ch_coeffs
    uint32_t _pad0;
};

#define _rf_ray(D)                                                    \
    ray_ok = pixel_ray<D>(p.dist_coeffs, image_id, kCameraModel,      \
                          float2((px - intrin.z) / intrin.x,          \
                                 (py - intrin.w) / intrin.y), raydir)

[shader("compute")]
[numthreads(64, 1, 1)]
void rasterize_fwd_triangle(uint3 wg: SV_GroupID, uint tid: SV_GroupThreadID,
                            uniform RasterFwdTriangleParams* pp) {
    RasterFwdTriangleParams p = *pp;
    uint image_id = wg.x;
    uint mt_y = wg.y;
    uint mt_x = wg.z;
    int tile_id = int(macro_tile_id(mt_y, mt_x, p.tile_width, p.macro_log2));

    int* tile_offsets =
        p.tile_offsets + image_id * p.tile_height * p.tile_width;

    // Load camera
    float* vm = p.viewmats + image_id * 16;
    float3x3 R;
    float3 ct;
    [ForceUnroll]
    for (int r = 0; r < 3; r++) {
        R[r] = float3(vm[4 * r + 0], vm[4 * r + 1], vm[4 * r + 2]);
        ct[r] = vm[4 * r + 3];
    }
    float4 intrin = p.intrins[image_id];

    float3 ray_o = transform_ray_o(R, ct);

    uint i = mt_y * TILE_SIZE_Y + tid / TILE_SIZE_X;
    uint j = mt_x * TILE_SIZE_X + tid % TILE_SIZE_X;
    float px = float(j) + 0.5f;
    float py = float(i) + 0.5f;

    bool inside = (i < p.height && j < p.width);

    float3 raydir = float3(0.0f);
    bool ray_ok = false;
    SS_DISPATCH_DIST(_rf_ray)
    inside = inside && ray_ok;
    if (kCameraModel == 4)
        ray_o += transform_ray_d(R, float3((px-intrin.z)/intrin.x, (py-intrin.w)/intrin.y, 0));
    float3 ray_d = transform_ray_d(R, raydir);

    bool done = !inside;

    // Debug contributor dump (card t_a43bf628): per-thread pixel state for
    // the ROI this pixel lands in. The host pre-fills the arena header
    // (layout: engine/EngineTriDump.h); null arena = off, zero overhead.
    uint* dump = (uint*)p.tri_dump;
    uint dump_K = 0;
    int dump_roi = -1;
    uint dump_base_rec = 0;
    uint dump_base_rt = 0;
    uint dump_ncontrib = 0;
    uint dump_nstored = 0;
    if (!is_null(dump)) {
        uint n_rois = dump[3];
        for (uint r = 0; r < n_rois; r++) {
            uint* ro = dump + TRI_DUMP_HDR + r * TRI_DUMP_ROI;
            int x0 = int(ro[0]), y0 = int(ro[1]);
            int x1 = int(ro[2]), y1 = int(ro[3]);
            if (i >= y0 && i < y1 && j >= x0 && j < x1) {
                dump_roi = int(r);
                dump_K = dump[2];
                uint local = uint(i - y0) * uint(x1 - x0) + uint(j - x0);
                dump_base_rec = ro[5] + local * dump_K * TRI_DUMP_REC;
                dump_base_rt = ro[6] + local * TRI_DUMP_RT;
                break;
            }
        }
    }

    uint pix_id_global = image_id * p.height * p.width + i * p.width + j;
    float T = 1.0f;
    uint cur_idx = 0;

    float median_depth = 0.0f;
    float median_prev_z = 0.0f;
    float median_prev_T = 1.0f;

    float3 pix_rgb = float3(0.0f);
    float pix_depth = 0.0f;
    float3 pix_normal = float3(0.0f);
    float3 pix2_rgb = float3(0.0f);
    float pix2_depth = 0.0f;
    float3 pix2_normal = float3(0.0f);
    float pix_score = 0.0f;

    int range_start = tile_offsets[tile_id];
    int range_end =
        (image_id == p.I - 1 &&
         tile_id == int(p.tile_width * p.tile_height) - 1)
            ? int(p.n_isects)
            : tile_offsets[tile_id + 1];
    uint num_batches =
        uint(max(range_end - range_start, 0) + int(TILE_AREA) - 1) /
        TILE_AREA;

    float mt_bx0 = float(mt_x * TILE_SIZE_X);
    float mt_by0 = float(mt_y * TILE_SIZE_Y);

    if (tid == 0)
        _done_count = 0;
    GroupMemoryBarrierWithGroupSync();
    if (done)
        InterlockedAdd(_done_count, 1);

    for (uint b = 0; b < num_batches; ++b) {
        GroupMemoryBarrierWithGroupSync();
        if (_done_count >= TILE_AREA)
            break;

        int batch_start = range_start + int(TILE_AREA * b);
        int idx = batch_start + int(tid);
        bool hit = false;
        if (idx < range_end) {
            int g = p.flatten_ids[idx];
            uint wi = uint(g) % p.N;
            // Cull on the projected bounds alone (aabb16 encodes outward, so
            // the quantized box is a superset): the triangle has no slab, and
            // each pixel tests its own coverage alpha below.
            float* r = scrt_row(p.s_screen, g);
            float opac = scrt_opac(r);
            hit = opac > ALPHA_THRESHOLD &&
                aabb_reaches_micro_tile(aabb16_decode(p.aabb[g], p.width, p.height),
                                        mt_bx0, mt_by0, float(TILE_SIZE_X));
            if (hit) {
                // FragmentFwd::load: re-derive the fragment from the world row
                FragTri f;
                float3 mean = float3(p.means[3 * wi], p.means[3 * wi + 1],
                                     p.means[3 * wi + 2]);
                float4 q = float4(p.quats[4 * wi], p.quats[4 * wi + 1],
                                  p.quats[4 * wi + 2], p.quats[4 * wi + 3]);
                float3 sc = float3(p.scales[3 * wi], p.scales[3 * wi + 1],
                                   p.scales[3 * wi + 2]);
                f.hardness = float2(p.hardness[wi * p.h_stride],
                                    p.hardness[wi * p.h_stride + 1]);
                map_opaque_triangle(mean, q, sc, f.verts[0], f.verts[1],
                                    f.verts[2]);
                // The three vertex colours (QUAL-5 C4): SCRT carries braw =
                // raw SH + 0.5 unclamped; ch rides on it and the single clamp
                // below IS the reference colormap(color + ch) (eval3d:116-119).
                float3 base = scrt_rgb(r);
                float3 ch0 = float3(p.ch_coeffs[wi * p.c_stride + 0],
                                    p.ch_coeffs[wi * p.c_stride + 1],
                                    p.ch_coeffs[wi * p.c_stride + 2]);
                float3 ch1 = float3(p.ch_coeffs[wi * p.c_stride + 3],
                                    p.ch_coeffs[wi * p.c_stride + 4],
                                    p.ch_coeffs[wi * p.c_stride + 5]);
                f.rgbs[0] = max(base + ch0, 0.0f);
                f.rgbs[1] =
                    max(base - ch0 * 0.5f + ch1 * sqrt(0.75f), 0.0f);
                f.rgbs[2] =
                    max(base - ch0 * 0.5f - ch1 * sqrt(0.75f), 0.0f);
                _batch_tri[tid] = f;
                if (kOutputScore != 0)
                    _score[tid] = _rf_splat_score(p.score_io, wi);
            }
        }
        _hit[tid] = hit ? 1u : 0u;

        GroupMemoryBarrierWithGroupSync();

        uint batch_size = min(TILE_AREA, uint(range_end - batch_start));
        for (uint t = 0; t < batch_size; ++t) {
            if (_hit[t] == 0u)
                continue;
            if (done)
                continue;
            FragTri f = _batch_tri[t];

            float alpha = evaluate_alpha_opaque_triangle(
                f.verts, f.hardness, ray_o, ray_d);
            if (alpha <= ALPHA_THRESHOLD)
                continue;

            float3 color_rgb;
            float color_depth;
            evaluate_color_opaque_triangle(f.verts, f.rgbs, ray_o, ray_d,
                                           color_rgb, color_depth);
            if (color_depth <= 0.0f)
                continue;

            // World-space plane normal flipped toward this pixel's ray (the
            // native eval3d convention; Python flipped a camera-space normal
            // toward the centroid at projection time).
            float3 color_normal = normalize(cross(f.verts[1] - f.verts[0],
                                                  f.verts[2] - f.verts[0]));
            if (dot(color_normal, ray_d) > 0.0f)
                color_normal = -color_normal;

            float next_T = T * (1.0f - alpha);

            if (kOutputMedian != 0) {
                if (median_prev_T >= 0.5f && next_T < 0.5f) {
                    float a = log(median_prev_T);
                    float bb = log(next_T);
                    float c = -0.6931471805599453f;  // ln(1/2)
                    float d = bb - a;
                    float fr = (abs(d) > 1e-20f) ? (c - a) / d : 0.0f;
                    median_depth =
                        median_prev_z + (color_depth - median_prev_z) * fr;
                }
                median_prev_T = next_T;
                median_prev_z = color_depth;
            }

            if (next_T > 1e-4f) {
                float vis = alpha * T;
                if (!is_null(p.out_max_blending)) {
                    // QUAL-5 C2: the reference's atomicMax target; vis >= 0
                    // so uint bit order == float order.
                    uint wi_mb = uint(p.flatten_ids[uint(batch_start) + t]) % p.N;
                    InterlockedMax(p.out_max_blending[wi_mb], asuint(vis));
                }
                float acc_depth = color_depth;
                if (kDistType != 0)
                    acc_depth = log(max(color_depth, DEPTH_DIST_EPS));
                if (kDistType != 0) {
                    pix2_rgb += color_rgb * color_rgb * vis;
                    pix2_depth += acc_depth * acc_depth * vis;
                    if (kDistType >= 3)
                        pix2_normal += color_normal * color_normal * vis;
                }
                pix_rgb += color_rgb * vis;
                pix_depth += acc_depth * vis;
                pix_normal += color_normal * vis;
                if (kOutputScore != 0) pix_score += vis * _score[t];
                if (dump_roi >= 0) {
                    dump_ncontrib++;
                    if (dump_nstored < dump_K) {
                        // Contributor record: re-derive the hit's barycentrics
                        // + per-vertex ch offsets (debug-only re-intersection;
                        // the shared math files stay untouched).
                        uint* rec = dump + dump_base_rec +
                                   dump_nstored * TRI_DUMP_REC;
                        float bu, bv;
                        ray_triangle_intersection_uvt(ray_o, ray_d, f.verts,
                                                      bu, bv, color_depth);
                        float bw = 1.0f - bu - bv;
                        uint wi_r = uint(p.flatten_ids[uint(batch_start) + t]) % p.N;
                        float s75 = sqrt(0.75f);
                        float3 ch0 = float3(p.ch_coeffs[wi_r * p.c_stride + 0],
                                            p.ch_coeffs[wi_r * p.c_stride + 1],
                                            p.ch_coeffs[wi_r * p.c_stride + 2]);
                        float3 ch1 = float3(p.ch_coeffs[wi_r * p.c_stride + 3],
                                            p.ch_coeffs[wi_r * p.c_stride + 4],
                                            p.ch_coeffs[wi_r * p.c_stride + 5]);
                        // Per-vertex ch offsets (the rgbs construction
                        // inverted): v0 = ch0, v1/v2 = -ch0/2 +/- s75*ch1.
                        float3 chi = bw * ch0 + bu * (-0.5f * ch0 + s75 * ch1)
                                  + bv * (-0.5f * ch0 - s75 * ch1);
                        rec[0] = asuint(float(wi_r));
                        rec[1] = asuint(float(uint(batch_start) + t));
                        rec[2] = asuint(float(dump_nstored));
                        rec[3] = asuint(alpha);
                        rec[4] = asuint(color_rgb.x);
                        rec[5] = asuint(color_rgb.y);
                        rec[6] = asuint(color_rgb.z);
                        rec[7] = asuint(bw);
                        rec[8] = asuint(bu);
                        rec[9] = asuint(bv);
                        rec[10] = asuint(chi.x);
                        rec[11] = asuint(chi.y);
                        rec[12] = asuint(chi.z);
                        rec[13] = asuint(T);
                        rec[14] = asuint(vis);
                        rec[15] = 0u;
                        dump_nstored++;
                    }
                }
                cur_idx = uint(batch_start) + t;
                T = next_T;
            } else {
                done = true;
                InterlockedAdd(_done_count, 1);
            }
        }
    }

    if (i < p.height && j < p.width) {
        p.out_T[pix_id_global] = T;
        if (kOutputMedian != 0)
            p.out_median[pix_id_global] = median_depth;
        if (kOutputScore != 0)
            p.score_io.out[pix_id_global] = pix_score / max(1.0f - T, 1e-10f);
        if (kDistType != 0) {
            float W = 1.0f - T;
            if (kDistType == 2 || kDistType == 4) {
                float3 dr = pix2_rgb * W - pix_rgb * pix_rgb;
                p.dist_rgb[3 * pix_id_global + 0] = dr.x;
                p.dist_rgb[3 * pix_id_global + 1] = dr.y;
                p.dist_rgb[3 * pix_id_global + 2] = dr.z;
            }
            if (kDistType >= 3) {
                float3 dn = pix2_normal * W - pix_normal * pix_normal;
                p.dist_normal[3 * pix_id_global + 0] = dn.x;
                p.dist_normal[3 * pix_id_global + 1] = dn.y;
                p.dist_normal[3 * pix_id_global + 2] = dn.z;
            }
            p.dist_depth[pix_id_global] =
                pix2_depth * W - pix_depth * pix_depth;
        }
        float invW = 1.0f / max(1.0f - T, 1e-10f);
        float out_depth = (kDistType != 0) ? exp(pix_depth * invW)
                                           : pix_depth * invW;
        p.out_rgb[3 * pix_id_global + 0] = pix_rgb.x;
        p.out_rgb[3 * pix_id_global + 1] = pix_rgb.y;
        p.out_rgb[3 * pix_id_global + 2] = pix_rgb.z;
        if (p.out_depth_on != 0) p.out_depth[pix_id_global] = out_depth;
        // composited in world space, stored in camera space
        pix_normal = undo_transform_ray_d(R, pix_normal);
        p.out_normal[3 * pix_id_global + 0] = pix_normal.x;
        p.out_normal[3 * pix_id_global + 1] = pix_normal.y;
        p.out_normal[3 * pix_id_global + 2] = pix_normal.z;
        p.out_last_ids[pix_id_global] = int(cur_idx);
        if (dump_roi >= 0) {
            // Side block: true/stored counts, overflow flag, final T and the
            // raw accumulated rgb (the reconstruction gate's target values).
            uint* rt = dump + dump_base_rt;
            rt[0] = dump_ncontrib;
            rt[1] = dump_nstored;
            rt[2] = (dump_ncontrib > dump_K) ? 1u : 0u;
            rt[3] = asuint(T);
            rt[4] = asuint(pix_rgb.x);
            rt[5] = asuint(pix_rgb.y);
            rt[6] = asuint(pix_rgb.z);
            rt[7] = 0u;
            if (dump_ncontrib > dump_K) {
                uint* ro = dump + TRI_DUMP_HDR + uint(dump_roi) * TRI_DUMP_ROI;
                InterlockedAdd(ro[7], 1u);
            }
        }
    }
}

#undef _rf_ray

// Spec IDs follow declaration order (see dist_spec.slang).
[SpecializationConstant]
const int kDistortion = 0;