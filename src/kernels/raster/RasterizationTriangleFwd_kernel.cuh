// Triangle tile rasterization forward CUDA kernel (TS-7): one block per
// micro-tile, mirroring rasterize_fwd_triangle.slang. The device math is
// delegated to the shared Slang triangle entry points
// (generated/primitive_opaque_triangle.cuh) so both backends agree.
#pragma once

#include <cuda.h>
#include <cuda_runtime.h>
#include <cstdint>

#include <cooperative_groups.h>
namespace cg = cooperative_groups;

#ifdef __CUDACC__
#include "generated/slang.cuh"
namespace SlangProjectionUtils {
#include "generated/set_namespace.cuh"
#include "generated/projection_utils.cuh"
}
namespace SlangTriangle {
#include "generated/set_namespace.cuh"
#include "generated/primitive_opaque_triangle.cuh"
}
#endif

#include "core/CameraDistortion.cuh"

#include <core/Common.cuh>
#include "core/AabbQuant.cuh"

#include "primitives/Primitive.cuh"
#include "shaders/screen_layout.h"

// One CUDA block per micro-tile (TILE_SIZE_X x TILE_SIZE_Y pixels, one
// thread per pixel); mirrors rasterize_fwd_triangle.slang's batch protocol.
inline constexpr uint32_t kTriTileArea = TILE_SIZE_X * TILE_SIZE_Y;

// Triangle fragment: world vertices (re-derived on load), the hardness pair,
// and three vertex colours (colormap applied on load, mirroring the Vulkan
// shader).
struct FragTri {
    FixedArray<float3, 3> verts;
    float2 hardness;
    FixedArray<float3, 3> rgbs;
};

template<
    CameraModelType camera_model,
    CameraDistortionType distortion,
    DistortionType dist_type,
    bool output_median,
    bool output_score
>
__global__ void rasterize_to_pixels_triangle_fwd_kernel(
    const uint32_t I,
    const uint32_t N,
    const uint32_t n_isects,
    const float *__restrict__ means,      // [N, 3]
    const float *__restrict__ quats,      // [N, 4]
    const float *__restrict__ scales,     // [N, 3]
    const float *__restrict__ hardness,   // [N, h_stride]
    const float *__restrict__ ch_coeffs,  // [N, c_stride]
    const float *__restrict__ s_screen,   // [I*N, SCRT_STRIDE]
    const float *__restrict__ viewmats,   // [I, 16] row-major
    const float4 *__restrict__ intrins,   // [I]
    const CameraDistortionCoeffsBuffer dist_coeffs_buffer,
    const uint2 *__restrict__ aabb,       // [I*N]
    const uint32_t image_width,
    const uint32_t image_height,
    const uint32_t tile_width,
    const uint32_t tile_height,
    const int macro_log2,
    const int32_t *__restrict__ tile_offsets,  // [I, tile_height, tile_width]
    const int32_t *__restrict__ flatten_ids,   // [n_isects]
    RenderOutput::Buffer render_colors,
    float *__restrict__ render_Ts,
    int32_t *__restrict__ last_ids,
    RenderOutput::Buffer render_distortions,
    float *__restrict__ render_median,
    const SplatScoreRender score,
    const uint32_t h_stride,
    const uint32_t c_stride
) {
    auto block = cg::this_thread_block();
    uint32_t tid = threadIdx.x;  // 0 .. kTriTileArea-1, one per pixel
    int32_t image_id = blockIdx.x;
    uint32_t mt_y = blockIdx.y;   // micro-tile row
    uint32_t mt_x = blockIdx.z;   // micro-tile column
    int32_t tile_id =
        (int32_t)((mt_y >> macro_log2) * tile_width + (mt_x >> macro_log2));

    tile_offsets += image_id * tile_height * tile_width;
    render_Ts += image_id * image_height * image_width;
    last_ids += image_id * image_height * image_width;
    if constexpr (output_median)
        render_median += image_id * image_height * image_width;

    // Camera load
    viewmats += image_id * 16;
    float4 intrin = intrins[image_id];
    float3x3 R = {
        viewmats[0], viewmats[1], viewmats[2],
        viewmats[4], viewmats[5], viewmats[6],
        viewmats[8], viewmats[9], viewmats[10],
    };
    float3 t = {viewmats[3], viewmats[7], viewmats[11]};
    float fx = intrin.x, fy = intrin.y, cx = intrin.z, cy = intrin.w;
    CameraDistortionCoeffsT<distortion> dist_coeffs =
        dist_coeffs_buffer.load<distortion>(image_id);
    float3 ray_o = SlangProjectionUtils::transform_ray_o(R, t);

    // This thread's pixel within the micro-tile
    uint32_t i = mt_y * TILE_SIZE_Y + tid / TILE_SIZE_X;
    uint32_t j = mt_x * TILE_SIZE_X + tid % TILE_SIZE_X;
    float px = (float)j + 0.5f;
    float py = (float)i + 0.5f;
    bool inside = (i < image_height && j < image_width);
    float3 raydir;
    inside &= SlangDistortion<distortion>::generate_ray(
        {(px - cx) / fx, (py - cy) / fy}, (int)camera_model, dist_coeffs,
        &raydir);
    // (The ORTHOGRAPHIC ray_o adjustment in the Gaussian kernel is dead code
    // here: triangles are gated to PINHOLE/FISHEYE per TS-1.)
    float3 ray_d = SlangProjectionUtils::transform_ray_d(R, raydir);

    bool done = !inside;
    int32_t pix_id = i * image_width + j;
    int32_t pix_id_global = image_id * image_height * image_width + pix_id;
    float T = 1.0f;
    uint32_t cur_idx = 0;

    [[maybe_unused]] float median_depth = 0.0f;
    [[maybe_unused]] float median_prev_z = 0.0f;
    [[maybe_unused]] float median_prev_T = 1.0f;

    RenderOutput pix_out = RenderOutput::zero();   // C = sum_j w_j c_j (raw)
    RenderOutput pix2_out = RenderOutput::zero();  // S = sum_j w_j c_j^2
    [[maybe_unused]] float pix_score = 0.0f;

    // Triangles overlapping this micro-tile's macro-tile
    int32_t range_start = tile_offsets[tile_id];
    int32_t range_end =
        (image_id == I - 1) && (tile_id == tile_width * tile_height - 1)
            ? n_isects
            : tile_offsets[tile_id + 1];
    const int32_t span = range_end > range_start ? range_end - range_start : 0;
    uint32_t num_batches =
        (uint32_t)((span + (int32_t)kTriTileArea - 1) / (int32_t)kTriTileArea);

    const float mt_bx0 = (float)(mt_x * TILE_SIZE_X);
    const float mt_by0 = (float)(mt_y * TILE_SIZE_Y);

    __shared__ FragTri splat_batch[kTriTileArea];
    __shared__ bool splat_hit[kTriTileArea];
    [[maybe_unused]] __shared__ float
        splat_score[output_score ? kTriTileArea : 1];

    // Collect and process triangle batches, one thread loads one triangle
    for (uint32_t b = 0; b < num_batches; ++b) {
        // Re-sync before the next batch overwrites shared memory; stop when
        // every pixel in the block is done.
        if (__syncthreads_count(done) >= (int)kTriTileArea)
            break;

        uint32_t batch_start = range_start + kTriTileArea * b;
        uint32_t idx = batch_start + tid;
        bool hit = false;
        if (idx < (uint32_t)range_end) {
            const int32_t g = flatten_ids[idx];
            const uint32_t wi = g % N;  // triangle is non-packed only
            // Cull on projected bounds alone (the triangle has no slab); each
            // pixel tests its own coverage alpha below.
            const float *row = s_screen + (int64_t)g * SCRT_STRIDE;
            hit = row[SCRT_OPAC] > ALPHA_THRESHOLD &&
                SlangProjectionUtils::aabb_reaches_micro_tile(
                    aabb16_decode(aabb[g], image_width, image_height),
                    mt_bx0, mt_by0, (float)TILE_SIZE_X);
            if (hit) {
                // Re-derive the fragment from the world row (the SCRT row
                // carries only base opacity + colour).
                FragTri f;
                const int64_t r3 = (int64_t)wi * 3;
                const float3 mean = {means[r3], means[r3 + 1], means[r3 + 2]};
                const float4 q = {quats[4 * wi], quats[4 * wi + 1],
                                  quats[4 * wi + 2], quats[4 * wi + 3]};
                const float3 sc = {scales[r3], scales[r3 + 1], scales[r3 + 2]};
                f.hardness = {hardness[(int64_t)wi * h_stride],
                              hardness[(int64_t)wi * h_stride + 1]};
                SlangTriangle::map_opaque_triangle(
                    mean, q, sc, &f.verts.m_data[0], &f.verts.m_data[1],
                    &f.verts.m_data[2]);
                // Three vertex colours: ch offsets on the colormapped base.
                const float3 base = {row[SCRT_RGB], row[SCRT_RGB + 1],
                                     row[SCRT_RGB + 2]};
                const int64_t c6 = (int64_t)wi * c_stride;
                const float3 ch0 = {ch_coeffs[c6 + 0], ch_coeffs[c6 + 1],
                                    ch_coeffs[c6 + 2]};
                const float3 ch1 = {ch_coeffs[c6 + 3], ch_coeffs[c6 + 4],
                                    ch_coeffs[c6 + 5]};
                const float3 half_ch0 = ch0 * 0.5f;
                const float3 s_ch1 = ch1 * sqrtf(0.75f);
                f.rgbs.m_data[0] = {fmaxf(base.x + ch0.x, 0.0f),
                                    fmaxf(base.y + ch0.y, 0.0f),
                                    fmaxf(base.z + ch0.z, 0.0f)};
                f.rgbs.m_data[1] = {fmaxf(base.x - half_ch0.x + s_ch1.x, 0.0f),
                                    fmaxf(base.y - half_ch0.y + s_ch1.y, 0.0f),
                                    fmaxf(base.z - half_ch0.z + s_ch1.z, 0.0f)};
                f.rgbs.m_data[2] = {fmaxf(base.x - half_ch0.x - s_ch1.x, 0.0f),
                                    fmaxf(base.y - half_ch0.y - s_ch1.y, 0.0f),
                                    fmaxf(base.z - half_ch0.z - s_ch1.z, 0.0f)};
                splat_batch[tid] = f;
                if constexpr (output_score) {
                    const float2 a = score.score[wi];
                    splat_score[tid] =
                        a.y > 0.0f ? __powf(a.x, score.exponent) : score.prior;
                }
            }
        }
        splat_hit[tid] = hit;

        // Wait for the other threads to collect this batch's triangles
        block.sync();

        uint32_t batch_size =
            min((uint32_t)kTriTileArea, (uint32_t)(range_end - batch_start));
        for (uint32_t tt = 0; tt < batch_size; ++tt) {
            if (!splat_hit[tt])  // triangle misses this micro-tile
                continue;
            if (done)
                continue;
            const FragTri f = splat_batch[tt];

            float alpha = SlangTriangle::evaluate_alpha_opaque_triangle(
                f.verts, f.hardness, ray_o, ray_d);
            if (alpha <= ALPHA_THRESHOLD)
                continue;

            float3 color_rgb;
            float color_depth;
            SlangTriangle::evaluate_color_opaque_triangle(
                f.verts, f.rgbs, ray_o, ray_d, &color_rgb, &color_depth);
            if (color_depth <= 0.0f)
                continue;

            // World-space plane normal flipped toward this pixel's ray.
            float3 color_normal = normalize(cross(
                f.verts.m_data[1] - f.verts.m_data[0],
                f.verts.m_data[2] - f.verts.m_data[0]));
            if (dot(color_normal, ray_d) > 0.0f)
                color_normal = -color_normal;

            const float next_T = T * (1.0f - alpha);

            if constexpr (output_median) {
                if (median_prev_T >= 0.5f && next_T < 0.5f) {
                    float la = __logf(median_prev_T);
                    float lb = __logf(next_T);
                    float c = -0.6931471805599453f;  // ln(1/2)
                    float d = lb - la;
                    float fr = (fabsf(d) > 1e-20f) ? (c - la) / d : 0.0f;
                    median_depth =
                        median_prev_z + (color_depth - median_prev_z) * fr;
                }
                median_prev_T = next_T;
                median_prev_z = color_depth;
            }

            if (next_T > 1e-4f) {
                const float vis = alpha * T;
                RenderOutput acc = RenderOutput::zero();
                acc.rgb = color_rgb;
                acc.depth = color_depth;
                acc.normal = color_normal;
                if constexpr (dist_has_depth(dist_type))
                    acc.depth = __logf(fmaxf(color_depth, DEPTH_DIST_EPS));
                if constexpr (dist_any(dist_type))
                    pix2_out += acc * acc * vis;
                pix_out += acc * vis;
                if constexpr (output_score)
                    pix_score += vis * splat_score[tt];
                cur_idx = batch_start + tt;
                T = next_T;
            } else {
                done = true;
            }
        }
    }

    if (i < image_height && j < image_width) {
        render_Ts[pix_id] = T;
        if constexpr (output_median)
            render_median[pix_id] = median_depth;
        if constexpr (output_score)
            score.out[pix_id_global] = pix_score / fmaxf(1.0f - T, 1e-10f);
        // Distortion: closed-form D = W*S - C^2 (before depth normalisation).
        if constexpr (dist_any(dist_type)) {
            const float W = 1.0f - T;
            RenderOutput distortion_out =
                pix2_out * W + pix_out * pix_out * -1.0f;
            distortion_out.saveDistortion<dist_type>(render_distortions,
                                                     pix_id_global);
        }
        // The triangle always writes a normal (RGB_DN); depth is gated by
        // allocation.
        const float invW = 1.0f / fmaxf(1.0f - T, 1e-10f);
        if constexpr (dist_has_depth(dist_type))
            pix_out.depth = __expf(pix_out.depth * invW);
        else
            pix_out.depth *= invW;
        pix_out.normal = SlangProjectionUtils::undo_transform_ray_d(
            R, pix_out.normal);
        pix_out.saveParamsToBuffer<RenderOutputType::RGB_DN>(render_colors,
                                                             pix_id_global);
        last_ids[pix_id] = static_cast<int32_t>(cur_idx);
    }
}

template<
    CameraModelType camera_model,
    CameraDistortionType distortion,
    DistortionType dist_type,
    bool output_median,
    bool output_score
>
void rasterize_to_pixels_triangle_fwd_kernel_wrapper(
    cudaStream_t stream,
    const uint32_t I,
    const uint32_t N,
    const uint32_t n_isects,
    const float *__restrict__ means,
    const float *__restrict__ quats,
    const float *__restrict__ scales,
    const float *__restrict__ hardness,
    const float *__restrict__ ch_coeffs,
    const float *__restrict__ s_screen,
    const float *__restrict__ viewmats,
    const float4 *__restrict__ intrins,
    const CameraDistortionCoeffsBuffer dist_coeffs_buffer,
    const uint2 *__restrict__ aabb,
    const uint32_t image_width,
    const uint32_t image_height,
    const uint32_t tile_width,
    const uint32_t tile_height,
    const int macro_log2,
    const int32_t *__restrict__ tile_offsets,
    const int32_t *__restrict__ flatten_ids,
    RenderOutput::Buffer render_colors,
    float *__restrict__ render_Ts,
    int32_t *__restrict__ last_ids,
    RenderOutput::Buffer render_distortions,
    float *__restrict__ render_median,
    const SplatScoreRender score,
    const uint32_t h_stride,
    const uint32_t c_stride
) {
    // One block per micro-tile; a macro-tile spans 1 << macro_log2 of them.
    dim3 threads = {kTriTileArea, 1, 1};
    dim3 grid = {I, tile_height << macro_log2, tile_width << macro_log2};

    rasterize_to_pixels_triangle_fwd_kernel<
        camera_model, distortion, dist_type, output_median, output_score
    ><<<grid, threads, 0, stream>>>(
        I, N, n_isects, means, quats, scales, hardness, ch_coeffs, s_screen,
        viewmats, intrins, dist_coeffs_buffer, aabb,
        image_width, image_height, tile_width, tile_height, macro_log2,
        tile_offsets, flatten_ids,
        render_colors, render_Ts, last_ids, render_distortions, render_median,
        score, h_stride, c_stride
    );
}