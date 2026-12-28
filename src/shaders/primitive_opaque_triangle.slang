// Opaque triangle splatting device math (TS-3 forward port + TS-4 backward
// wrappers). Verbatim ports of the Python-era primitive_opaque_triangle_
// eval3d.slang / projection_utils.slang (origin/dev-mid2026). Vertex
// derivation stays inside the differentiable chain so bwd_diff reaches
// mean/quat/scale (docs/notes/triangle-splatting.md) -- the answer to the
// TS+ allegation. Entry points carry [CudaDeviceExport]: slangc -target
// cuda only emits exported functions, so build.bash's standalone
// registration yields generated/primitive_opaque_triangle.cuh; the
// attribute is a spirv no-op (ForceInline where callers define it), so
// Vulkan behaviour is unchanged. Pragma-once safe when already parsed.
#pragma once
#ifndef _PRIMITIVE_OPAQUE_TRIANGLE_SLANG_INC
#define _PRIMITIVE_OPAQUE_TRIANGLE_SLANG_INC

#include "projection_utils.slang"

// Effective near/far of the Python-era cull: the VJP wrappers hardcode
// 0.0f / 1e30f (primitive_opaque_triangle_eval3d.slang:195/223) and the
// native forward launcher has no camera planes to pass either.
static const float kTriNearPlane = 0.0f;
static const float kTriFarPlane = 1e30f;

// Derive the three world-space vertices from the 2DGS-style world row. The
// z-scale is the parked-scale trick: sz = scale.z - (scale.x + scale.y)/2
// keeps the triangle in the x-y plane while scale.z stays trainable.
[ForceInline]
[Differentiable]
[CudaDeviceExport]
void map_opaque_triangle(
    float3 mean, float4 quat, float3 scale,
    out float3 vert0, out float3 vert1, out float3 vert2
) {
    float sx = exp(scale.x),
          sy = exp(scale.y),
          sz = scale.z - 0.5 * (scale.x + scale.y);
    float3x3 M = normalized_quat_to_rotmat(normalize(quat));
    vert0 = mul(M, float3(sx, 0, 0)) + mean;
    vert1 = mul(M, float3(sx * (-0.5 + sz), sy, 0)) + mean;
    vert2 = mul(M, float3(sx * (-0.5 - sz), -sy, 0)) + mean;
}

// Ray-triangle intersection, plane-normal form of the Python source
// (n = e0 x e1, q = ro x d): (u, v) barycentric weights of vert1/vert2, t
// the distance along ray_d. The comparison set is inclusive, as upstream.
[ForceInline]
[Differentiable]
[CudaDeviceExport]
bool ray_triangle_intersection_uvt(
    float3 ray_o, float3 ray_d,
    float3 verts[3],
    out float u, out float v, out float t
) {
    float3 v1v0 = verts[1] - verts[0];
    float3 v2v0 = verts[2] - verts[0];
    float3 rov0 = ray_o - verts[0];
    float3 n = cross(v1v0, v2v0);
    float3 q = cross(rov0, ray_d);
    float d = 1.0 / dot(ray_d, n);
    u = d * dot(-q, v2v0);
    v = d * dot(q, v1v0);
    t = d * dot(-n, rov0);
    return (u >= 0.0 && v >= 0.0 && (u + v) <= 1.0 && t >= 0.0);
}

// Coverage alpha: the barycentric edge-distance metric scaled by
// (2 + sqrt(2)), sharpened by the hardness.y exponent, scaled by the
// hardness.x opacity and capped at 0.995 like every opaque primitive.
[ForceInline]
[Differentiable]
[CudaDeviceExport]
float evaluate_alpha_opaque_triangle(
    float3 verts[3], float2 hardness,
    float3 ray_o, float3 ray_d
) {
    float u, v, t;
    if (!ray_triangle_intersection_uvt(ray_o, ray_d, verts, u, v, t))
        return 0.0f;
    float opac = min(min(u, v), sqrt(0.5f) * (1.0f - u - v)) * (2.0f + sqrt(2.0f));
    float h = clamp(hardness.y, 0.0f, 0.9999f);
    float w = 1.0 - pow(1.0 - opac, 1.0 / (1.0 - h));
    float o = hardness.x;
    return opac < 0.0f ? 0.0f : min(o * w, 0.995f);
}

// Barycentric colour at the hit point. The intersection result is not
// re-checked (upstream): callers only evaluate where alpha passed the
// threshold, so the hit exists. depth is the intersection distance t.
[ForceInline]
[Differentiable]
[CudaDeviceExport]
void evaluate_color_opaque_triangle(
    float3 verts[3], float3 rgbs[3],
    float3 ray_o, float3 ray_d,
    out float3 color, out float depth
) {
    float u, v;
    ray_triangle_intersection_uvt(ray_o, ray_d, verts, u, v, depth);
    float w = 1.0f - u - v;
    color = rgbs[0] * w + rgbs[1] * u + rgbs[2] * v;
}

// TS-4 backward: plain (non-differentiable) VJP wrappers -- the raster
// backward calls these with compositing cotangent seeds. DifferentialPair/
// bwd_diff as in the Python-era primitive_opaque_triangle_eval3d.slang.

// dL/d(mean, quat, scale) from dL/d(verts): the vertex derivation inverted.
[ForceInline]
[CudaDeviceExport]
void map_opaque_triangle_vjp(
    float3 mean, float4 quat, float3 scale,
    float3 v_vert0, float3 v_vert1, float3 v_vert2,
    out float3 v_mean, out float4 v_quat, out float3 v_scale
) {
    DifferentialPair<float3> dp_mean = diffPair(mean);
    DifferentialPair<float4> dp_quat = diffPair(quat);
    DifferentialPair<float3> dp_scale = diffPair(scale);
    bwd_diff(map_opaque_triangle)(
        dp_mean, dp_quat, dp_scale, v_vert0, v_vert1, v_vert2);
    v_mean = dp_mean.d;
    v_quat = dp_quat.d;
    v_scale = dp_scale.d;
}

// Bundled backward fragment: alpha, colour, depth and plane normal in one
// differentiable pass delegating to the forward functions, so bwd_diff
// differentiates the max(base +/- ch, 0) clamp itself (mask "base +/- ch >= 0").
[ForceInline]
[Differentiable]
[CudaDeviceExport]
void evaluate_opaque_triangle_frag(
    float3 verts[3], float3 base, float3 ch0, float3 ch1,
    float2 hardness, float3 ray_o, float3 ray_d,
    out float alpha, out float3 color, out float depth, out float3 normal
) {
    float a = evaluate_alpha_opaque_triangle(verts, hardness, ray_o, ray_d);
    float3 rgbs[3];
    rgbs[0] = max(base + ch0, 0.0f);
    float s75 = sqrt(0.75f);
    rgbs[1] = max(base - ch0 * 0.5f + ch1 * s75, 0.0f);
    rgbs[2] = max(base - ch0 * 0.5f - ch1 * s75, 0.0f);
    float3 c_rgb;
    float c_depth;
    evaluate_color_opaque_triangle(verts, rgbs, ray_o, ray_d, c_rgb, c_depth);
    // The forward's per-pixel normal flipped toward this pixel's ray
    // (rasterize_fwd_triangle.slang); Python flipped a camera-space normal
    // toward the centroid at projection time.
    float3 nrm = normalize(cross(verts[1] - verts[0], verts[2] - verts[0]));
    if (dot(nrm, ray_d) > 0.0f)
        nrm = -nrm;

    alpha = a;
    color = c_rgb;
    depth = c_depth;
    normal = nrm;
}

// Seeds match evaluate_opaque_triangle_frag's outs (alpha, color, depth,
// normal). Outputs: vertex/base/ch/hardness/ray gradients -- base to the
// SCRT row, ch+hardness to the world row, ray to the viewmat epilogue.
[ForceInline]
[CudaDeviceExport]
void evaluate_opaque_triangle_frag_vjp(
    float3 verts[3], float3 base, float3 ch0, float3 ch1,
    float2 hardness, float3 ray_o, float3 ray_d,
    float v_alpha, float3 v_color, float v_depth, float3 v_normal,
    out float3 v_verts[3], out float3 v_base, out float3 v_ch0, out float3 v_ch1,
    out float2 v_hardness, out float3 v_ray_o, out float3 v_ray_d
) {
    DifferentialPair<float3[3]> dp_verts = diffPair(verts);
    DifferentialPair<float3> dp_base = diffPair(base);
    DifferentialPair<float3> dp_ch0 = diffPair(ch0);
    DifferentialPair<float3> dp_ch1 = diffPair(ch1);
    DifferentialPair<float2> dp_hardness = diffPair(hardness);
    DifferentialPair<float3> dp_ray_o = diffPair(ray_o);
    DifferentialPair<float3> dp_ray_d = diffPair(ray_d);
    bwd_diff(evaluate_opaque_triangle_frag)(
        dp_verts, dp_base, dp_ch0, dp_ch1, dp_hardness, dp_ray_o, dp_ray_d,
        v_alpha, v_color, v_depth, v_normal);
    v_verts = dp_verts.d;
    v_base = dp_base.d;
    v_ch0 = dp_ch0.d;
    v_ch1 = dp_ch1.d;
    v_hardness = dp_hardness.d;
    v_ray_o = dp_ray_o.d;
    v_ray_d = dp_ray_d.d;
}

#endif  // _PRIMITIVE_OPAQUE_TRIANGLE_SLANG_INC