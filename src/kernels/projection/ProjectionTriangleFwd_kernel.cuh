// Triangle projection forward CUDA kernel (TS-7): one thread per
// (camera, triangle), mirroring projection_fwd_triangle.slang. The device
// math is delegated to the shared Slang triangle entry points
// (generated/primitive_opaque_triangle.cuh) so both backends agree.
#pragma once

#include <cuda.h>
#include <cuda_runtime.h>
#include <cstdint>

#ifdef __CUDACC__
#include "generated/slang.cuh"
namespace SlangProjectionUtils {
#include "generated/set_namespace.cuh"
#include "generated/projection_utils.cuh"
}
namespace SlangHarmonics {
#include "generated/set_namespace.cuh"
#include "generated/harmonics.cuh"
}
namespace SlangTriangle {
#include "generated/set_namespace.cuh"
#include "generated/primitive_opaque_triangle.cuh"
}
#endif

#include "core/CameraDistortion.cuh"

#include <core/Common.cuh>
#include <core/Tensor.h>
#include "core/AabbQuant.cuh"
#include "shaders/screen_layout.h"

// Near/far clip planes; mirrors kTriNearPlane/kTriFarPlane in
// primitive_opaque_triangle.slang (not exported to the CUDA header).
static constexpr float kTriNearPlane = 0.0f;
static constexpr float kTriFarPlane = 1e30f;

// View->camera transform; mirrors SlangProjectionUtils::posW2C, which
// projection_utils.slang does not CudaDeviceExport.
static __device__ __forceinline__ float3 triangle_pos_w2c(const float3x3& R,
                                                          const float3& t,
                                                          float3 p) {
    return {dot(R[0], p) + t.x, dot(R[1], p) + t.y, dot(R[2], p) + t.z};
}

// 2D cross product; mirrors projection_utils.slang's det().
static __device__ __forceinline__ float triangle_det(float2 u, float2 v) {
    return u.x * v.y - u.y * v.x;
}

// Sorting depth; mirrors projection_utils.slang's get_sorting_depth().
// Triangles are gated to PINHOLE/FISHEYE (TS-1), so only these branches
// are reachable.
static __device__ __forceinline__ float triangle_sorting_depth(
    CameraModelType camera_model, float3 p) {
    if (camera_model == CameraModelType::PINHOLE)
        return p.z;
    const float x2 = p.x * p.x, y2 = p.y * p.y, z2 = p.z * p.z;
    return x2 * x2 * x2 + y2 * y2 * y2 + z2 * (z2 * z2 - x2 * y2);
}

// SCRT row writer; mirrors screen.slang's scrt_store (Vulkan-only helper).
static __device__ __forceinline__ void scrt_store_triangle(float* row,
                                                           float opacity,
                                                           float3 rgb) {
    row[SCRT_OPAC] = opacity;
    row[SCRT_RGB] = rgb.x;
    row[SCRT_RGB + 1] = rgb.y;
    row[SCRT_RGB + 2] = rgb.z;
}

template<
    CameraModelType camera_model,
    CameraDistortionType distortion,
    int VALUE_BITS
>
__global__ void projection_triangle_fwd_kernel(
    const int64_t N,
    const int32_t C,
    const float *__restrict__ means,       // [N, 3]
    const float *__restrict__ quats,       // [N, 4]
    const float *__restrict__ scales,      // [N, 3]
    const float *__restrict__ hardness,    // [N, h_stride]
    const float *__restrict__ features_dc, // [N, 3]
    const float *__restrict__ features_sh, // [N, sh_stride]
    const float *__restrict__ viewmats,    // [C, 16] row-major
    const float4 *__restrict__ intrins,    // [C]
    const CameraDistortionCoeffsBuffer dist_coeffs,
    uint2 *__restrict__ out_aabb,          // [C*N]
    float *__restrict__ out_depths,        // [C*N]
    float *__restrict__ s_screen,          // [C*N, SCRT_STRIDE], nullable
    const uint8_t *__restrict__ sh_value_packed,
    const float2 *__restrict__ sh_value_bounds,
    const uint32_t num_sh_buffer,
    const int64_t sh_bounds_stride,
    const uint32_t sh_stride,
    const uint32_t h_stride,
    const uint32_t width,
    const uint32_t height,
    const uint32_t sh_degree,
    const uint32_t sb_lobes,
    const uint32_t sb_base
) {
    const int64_t idx = (int64_t)blockIdx.x * blockDim.x + threadIdx.x;
    if (idx >= (int64_t)C * N)
        return;
    const int32_t cid = (int32_t)((idx / N) % C);
    const int32_t gid = (int32_t)(idx % N);

    // Camera for this (camera, triangle) slot.
    const float *vm = viewmats + (int64_t)cid * 16;
    float3x3 R = {
        vm[0], vm[1], vm[2],
        vm[4], vm[5], vm[6],
        vm[8], vm[9], vm[10],
    };
    float3 t = {vm[3], vm[7], vm[11]};
    const float4 intrin = intrins[cid];
    const CameraDistortionCoeffsT<distortion> dist =
        dist_coeffs.load<distortion>(cid);

    // Triangle world row; entries 0-2 are the standard _BasePrimitive3DGS
    // rows (entries 6/7 ride hardness/ch_coeffs, unused by forward).
    const int64_t r3 = (int64_t)gid * 3;
    const float3 mean = {means[r3], means[r3 + 1], means[r3 + 2]};
    const float4 quat = {quats[4 * gid], quats[4 * gid + 1],
                         quats[4 * gid + 2], quats[4 * gid + 3]};
    const float3 scale = {scales[r3], scales[r3 + 1], scales[r3 + 2]};
    const float2 hard = {hardness[(int64_t)gid * h_stride],
                         hardness[(int64_t)gid * h_stride + 1]};
    const float3 dc = {features_dc[r3], features_dc[r3 + 1],
                       features_dc[r3 + 2]};

    float4 aabb = make_float4(0.0f, 0.0f, 0.0f, 0.0f);
    float depth = 0.0f;
    bool ok = false;
    {
        const float3 mean_c = triangle_pos_w2c(R, t, mean);
        // Depth cull: FISHEYE culls on radial distance, PINHOLE on z.
        const float cull_zc = camera_model == CameraModelType::FISHEYE
            ? length(mean_c) : mean_c.z;
        if (cull_zc >= kTriNearPlane && cull_zc <= kTriFarPlane) {
            // Vertex derivation lives inside the projection so the backward
            // can reach mean/quat/scale.
            float3 v0, v1, v2;
            SlangTriangle::map_opaque_triangle(mean, quat, scale,
                                               &v0, &v1, &v2);
            const float3 v0c = triangle_pos_w2c(R, t, v0);
            const float3 v1c = triangle_pos_w2c(R, t, v1);
            const float3 v2c = triangle_pos_w2c(R, t, v2);
            const float3 cull_z = camera_model == CameraModelType::FISHEYE
                ? make_float3(length(v0c), length(v1c), length(v2c))
                : make_float3(v0c.z, v1c.z, v2c.z);
            const bool z_ok =
                cull_z.x >= kTriNearPlane && cull_z.x <= kTriFarPlane &&
                cull_z.y >= kTriNearPlane && cull_z.y <= kTriFarPlane &&
                cull_z.z >= kTriNearPlane && cull_z.z <= kTriFarPlane;
            if (z_ok) {
                float2 uv0, uv1, uv2;
                bool all_valid = true;
                if (camera_model == CameraModelType::FISHEYE) {
                    all_valid &= SlangDistortion<distortion>::fisheye_proj_nav(
                        v0c, intrin, dist, &uv0);
                    all_valid &= SlangDistortion<distortion>::fisheye_proj_nav(
                        v1c, intrin, dist, &uv1);
                    all_valid &= SlangDistortion<distortion>::fisheye_proj_nav(
                        v2c, intrin, dist, &uv2);
                } else {
                    all_valid &= SlangDistortion<distortion>::persp_proj_nav(
                        v0c, intrin, dist, &uv0);
                    all_valid &= SlangDistortion<distortion>::persp_proj_nav(
                        v1c, intrin, dist, &uv1);
                    all_valid &= SlangDistortion<distortion>::persp_proj_nav(
                        v2c, intrin, dist, &uv2);
                }
                if (all_valid) {
                    // Tight rectangular bbox. The y-span mask compared
                    // against width is a verbatim mirror of the quirk in
                    // projection_fwd_triangle.slang (kept for parity).
                    const float2 e0 = uv1 - uv0, e1 = uv2 - uv1,
                                 e2 = uv0 - uv2;
                    const float denom = sqrtf(e0.x * e0.x + e0.y * e0.y) +
                        sqrtf(e1.x * e1.x + e1.y * e1.y) +
                        sqrtf(e2.x * e2.x + e2.y * e2.y);
                    const float dmax = fabsf(triangle_det(e0, e1)) / denom;
                    const float offset =
                        (1.0f / (1.0f - exp2f(-1.0f / (1.0f - hard.y))) -
                         1.0f) * dmax;
                    float xmax = fmaxf(fmaxf(uv0.x, uv1.x), uv2.x) + offset;
                    float xmin = fminf(fminf(uv0.x, uv1.x), uv2.x) - offset;
                    float ymax = fmaxf(fmaxf(uv0.y, uv1.y), uv2.y) + offset;
                    float ymin = fminf(fminf(uv0.y, uv1.y), uv2.y) - offset;
                    const bool in_image = !(
                        xmax <= 0.0f || xmin >= (float)width ||
                        ymax <= 0.0f || ymin >= (float)height ||
                        (mean_c.z <= 0.0f &&
                         ((xmin <= 0.0f && xmax >= (float)width) ||
                          (ymin <= 0.0f && ymax >= (float)width))));
                    if (in_image) {
                        aabb = make_float4(xmin, ymin, xmax, ymax);
                        depth = triangle_sorting_depth(
                            camera_model, (v0c + v1c + v2c) / 3.0f);
                        ok = true;
                    }
                }
            }
        }
    }

    // braw = raw SH + 0.5, unclamped (QUAL-5 C4, mirrors the Vulkan
    // projection): the rasterizer adds per-vertex ch offsets and clamps
    // once -- max(braw +/- ch, 0) is the reference colormap(color + ch).
    float3 rgb = make_float3(0.0f, 0.0f, 0.0f);
    if (ok) {
        const ShQuantAddr sha = sh_quant_addr(num_sh_buffer, sh_bounds_stride);
        if constexpr (VALUE_BITS == 8)
            rgb = SlangHarmonics::row_to_color_raw_q8(
                (int)sh_degree, (int)sb_lobes, (int)sb_base, mean, R, t, dc,
                (uchar *)sh_value_packed, (float2 *)sh_value_bounds,
                sha.base(gid), sha.bounds_stride, sha.pair_pitch);
        else if constexpr (VALUE_BITS == 16)
            rgb = SlangHarmonics::row_to_color_raw_q16(
                (int)sh_degree, (int)sb_lobes, (int)sb_base, mean, R, t, dc,
                (ushort *)sh_value_packed, (float2 *)sh_value_bounds,
                sha.base(gid), sha.bounds_stride, sha.pair_pitch);
        else
            rgb = SlangHarmonics::row_to_color_raw(
                (int)sh_degree, (int)sb_lobes, (int)sb_base, mean, R, t, dc,
                (float3 *)(features_sh + (int64_t)gid * sh_stride));
        rgb = rgb + make_float3(0.5f, 0.5f, 0.5f);
    }

    // Store: clamp, degenerate cull, 16-bit AABB encode (projection_fwd
    // semantics).
    if (ok) {
        aabb.x = fminf(fmaxf(aabb.x, 0.0f), (float)width);
        aabb.y = fminf(fmaxf(aabb.y, 0.0f), (float)height);
        aabb.z = fminf(fmaxf(aabb.z, 0.0f), (float)width);
        aabb.w = fminf(fmaxf(aabb.w, 0.0f), (float)height);
    }
    if (ok && aabb.z - aabb.x > 1e-3f && aabb.w - aabb.y > 1e-3f) {
        if (s_screen != nullptr)
            scrt_store_triangle(s_screen + idx * SCRT_STRIDE, hard.x, rgb);
        out_aabb[idx] = aabb16_encode(aabb, width, height);
        out_depths[idx] = depth;
    } else {
        out_aabb[idx] = make_uint2(0u, 0u);
        out_depths[idx] = 0.0f;
    }
}

template<
    CameraModelType camera_model,
    CameraDistortionType distortion
>
void projection_triangle_fwd_kernel_wrapper(
    cudaStream_t stream,
    const int64_t N,
    const int32_t C,
    const float *__restrict__ means,
    const float *__restrict__ quats,
    const float *__restrict__ scales,
    const float *__restrict__ hardness,
    const float *__restrict__ features_dc,
    const float *__restrict__ features_sh,
    const float *__restrict__ viewmats,
    const float4 *__restrict__ intrins,
    const CameraDistortionCoeffsBuffer dist_coeffs,
    uint2 *__restrict__ out_aabb,
    float *__restrict__ out_depths,
    float *__restrict__ s_screen,
    const uint8_t *__restrict__ sh_value_packed,
    const float2 *__restrict__ sh_value_bounds,
    const uint32_t num_sh_buffer,
    const int sh_value_bits,
    const int64_t sh_bounds_stride,
    const uint32_t sh_stride,
    const uint32_t h_stride,
    const uint32_t width,
    const uint32_t height,
    const uint32_t sh_degree,
    const uint32_t sb_lobes,
    const uint32_t sb_base
) {
    // One thread per (camera, triangle); 128 threads per block, 1D grid
    // (the CUDA grid.x limit removes any need for the Vulkan workgroup
    // folding).
    const int64_t total = (int64_t)C * N;
    dim3 threads = {128, 1, 1};
    dim3 grid = {(unsigned)((total + 127) / 128), 1, 1};

    // SH value quantization dispatch; a null packed buffer reads as fp32
    // (mirrors vkk::resolve_sh_quant on the Vulkan side).
    #define _PT_LAUNCH(VB) \
        projection_triangle_fwd_kernel<camera_model, distortion, VB> \
            <<<grid, threads, 0, stream>>>( \
            N, C, means, quats, scales, hardness, features_dc, features_sh, \
            viewmats, intrins, dist_coeffs, out_aabb, out_depths, s_screen, \
            sh_value_packed, sh_value_bounds, num_sh_buffer, sh_bounds_stride, \
            sh_stride, h_stride, width, height, sh_degree, sb_lobes, sb_base)

    if (sh_value_bits == 8 && sh_value_packed != nullptr)
        _PT_LAUNCH(8);
    else if (sh_value_bits == 16 && sh_value_packed != nullptr)
        _PT_LAUNCH(16);
    else
        _PT_LAUNCH(32);
    #undef _PT_LAUNCH
}