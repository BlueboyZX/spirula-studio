// Shared CAS scatter helpers for projection backward (Gaussian + triangle).
// Needs atomic_float, harmonics, and proj_bwd_common (PbGrads) included first.

// ---- CAS scatter helpers (mirror atomicAddFVec / the atomic SH writes) ----

[ForceInline]
void pb_add1(float* dst, float v) {
    atomic_add_f32(dst, isfinite(v) ? v : 0.0f);
}
[ForceInline]
void pb_add3(float* dst, float3 v) {
    pb_add1(dst, v.x);
    pb_add1(dst + 1, v.y);
    pb_add1(dst + 2, v.z);
}
[ForceInline]
void pb_add4(float* dst, float4 v) {
    pb_add1(dst, v.x);
    pb_add1(dst + 1, v.y);
    pb_add1(dst + 2, v.z);
    pb_add1(dst + 3, v.w);
}

// CUDA's per-coefficient predicate (isfinite(dot) && dot != 0) from
// _sh_coeffs_to_color_vjp<2>, then one CAS add per channel.
[ForceInline]
void pb_scatter_coeff(float* dst, float3 v) {
    float d = dot(v, v);
    if (isfinite(d) && d != 0.0f) {
        atomic_add_f32(dst, v.x);
        atomic_add_f32(dst + 1, v.y);
        atomic_add_f32(dst + 2, v.z);
    }
}

// The colour gradients into the splat's features_sh gradient row `v_row`.
[ForceInline]
void pb_scatter_color(float* v_row, PbGrads g, int sb_base) {
    const int K = kShDegree * (kShDegree + 2);
    for (int j = 0; j < K; j++)
        pb_scatter_coeff(v_row + 3 * j, g.v_sh[j]);
    for (int j = 0; j < 2 * kSbLobes; j++)
        pb_scatter_coeff(v_row + 3 * (sb_base + j), g.v_sb[j]);
}

// v_R / v_t -> v_viewmats[cid] (row-major [4,4]; only the 3x4 block).
[ForceInline]
void pb_scatter_viewmat(float* v_viewmats, uint cid, float3x3 v_R,
                        float3 v_t) {
    float* dst = v_viewmats + cid * 16;
    [ForceUnroll]
    for (int i = 0; i < 3; i++) {
        atomic_add_f32(dst + i * 4 + 0, v_R[i].x);
        atomic_add_f32(dst + i * 4 + 1, v_R[i].y);
        atomic_add_f32(dst + i * 4 + 2, v_R[i].z);
    }
    atomic_add_f32(dst + 0 * 4 + 3, v_t.x);
    atomic_add_f32(dst + 1 * 4 + 3, v_t.y);
    atomic_add_f32(dst + 2 * 4 + 3, v_t.z);
}
