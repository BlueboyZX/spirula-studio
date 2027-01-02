// Opaque triangle splatting device math (TS-3 forward port). The bodies are
// verbatim ports of the Python-era primitive_opaque_triangle_eval3d.slang /
// projection_utils.slang (origin/dev-mid2026): vertex derivation, ray-
// triangle intersection, the barycentric coverage alpha and the
// barycentric colour mix. Forward-only: the backward wrappers (vjp) are
// TS-4's, which will also settle the differentiability dance - the vertex
// derivation stays inside the projection so bwd_diff reaches mean/quat/
// scale (docs/notes/triangle-splatting.md). Include under the caller's
// CudaDeviceExport dance; pragma-once safe when already parsed.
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

#endif  // _PRIMITIVE_OPAQUE_TRIANGLE_SLANG_INC