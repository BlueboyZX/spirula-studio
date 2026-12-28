// The opaque triangle fragment evaluation (shaders/primitive_opaque_triangle.slang)
// plus its shipped backward VJP wrappers, one case per thread, for
// backend/vulkan/tests/triangle_grad_test.cpp. Record layouts must match the
// kIn* / kOut* offsets there.

#define CudaDeviceExport ForceInline
#include "shaders/primitive_opaque_triangle.slang"
#undef CudaDeviceExport

static const uint IN_STRIDE = 48;
static const uint OUT_STRIDE = 48;
static const uint OUT_GRAD = 8;

struct TriangleTestParams {
    float* in;
    float* out;
    uint32_t n;
};

float3 ld3(float* p, uint i) { return float3(p[i], p[i + 1], p[i + 2]); }
void st3(float* p, uint i, float3 v) { p[i] = v.x; p[i + 1] = v.y; p[i + 2] = v.z; }

[shader("compute")]
[numthreads(64, 1, 1)]
void triangle_eval(uint3 tid: SV_DispatchThreadID, uniform TriangleTestParams p) {
    uint k = tid.x;
    if (k >= p.n) return;
    float* in = p.in + k * IN_STRIDE;
    float* out = p.out + k * OUT_STRIDE;

    float3 mean = ld3(in, 0);
    float4 quat = float4(in[3], in[4], in[5], in[6]);
    float3 scale = ld3(in, 7);
    float2 hardness = float2(in[10], in[11]);
    float3 dc = ld3(in, 12);
    float3 ch0 = ld3(in, 15);
    float3 ch1 = ld3(in, 18);
    float3 ray_o = ld3(in, 21);
    float3 ray_d = ld3(in, 24);
    float v_alpha = in[27];
    float3 v_color = ld3(in, 28);
    float v_depth = in[31];
    float3 v_normal = ld3(in, 32);

    const float C0 = 0.2820947917738781f;
    float3 raw = C0 * dc;
    float3 braw = raw + 0.5f;
    float3 base = max(braw, 0.0f);

    float3 verts[3];
    map_opaque_triangle(mean, quat, scale, verts[0], verts[1], verts[2]);

    float alpha; float3 color; float depth; float3 normal;
    evaluate_opaque_triangle_frag(verts, base, ch0, ch1, hardness, ray_o, ray_d,
                                  alpha, color, depth, normal);

    float3 v_verts[3];
    float3 v_base, v_ch0, v_ch1, v_ray_o, v_ray_d;
    float2 v_hardness;
    evaluate_opaque_triangle_frag_vjp(verts, base, ch0, ch1, hardness, ray_o, ray_d,
                                      v_alpha, v_color, v_depth, v_normal,
                                      v_verts, v_base, v_ch0, v_ch1, v_hardness,
                                      v_ray_o, v_ray_d);
    float3 v_mean; float4 v_quat; float3 v_scale;
    map_opaque_triangle_vjp(mean, quat, scale, v_verts[0], v_verts[1], v_verts[2],
                            v_mean, v_quat, v_scale);

    float3 v_dc = v_base * C0 * float3(braw.x >= 0.0f ? 1.0f : 0.0f,
                                       braw.y >= 0.0f ? 1.0f : 0.0f,
                                       braw.z >= 0.0f ? 1.0f : 0.0f);

    out[0] = alpha;
    st3(out, 1, color);
    out[4] = depth;
    st3(out, 5, normal);
    st3(out, OUT_GRAD, v_mean);
    out[11] = v_quat.x; out[12] = v_quat.y; out[13] = v_quat.z; out[14] = v_quat.w;
    st3(out, 15, v_scale);
    out[18] = v_hardness.x; out[19] = v_hardness.y;
    st3(out, 20, v_dc);
    st3(out, 23, v_ch0);
    st3(out, 26, v_ch1);
    st3(out, 29, v_ray_o);
    st3(out, 32, v_ray_d);
}