#pragma once

#include "generated/slang.cuh"

struct SurfelHit_0
{
    float g_0;
    float t_hit_0;
};

inline __device__ SurfelHit_0 SurfelHit_x24_syn_dzero_0()
{
    SurfelHit_0 result_0;
    (&result_0)->g_0 = 0.0f;
    (&result_0)->t_hit_0 = 0.0f;
    return result_0;
}

inline __device__ SurfelHit_0 SurfelHit_x24_syn_dadd_0(SurfelHit_0 * SLANG_anonymous_0_0, SurfelHit_0 * SLANG_anonymous_1_0)
{
    SurfelHit_0 result_1;
    (&result_1)->g_0 = SLANG_anonymous_0_0->g_0 + SLANG_anonymous_1_0->g_0;
    (&result_1)->t_hit_0 = SLANG_anonymous_0_0->t_hit_0 + SLANG_anonymous_1_0->t_hit_0;
    return result_1;
}

inline __device__ Matrix<float, 3, 3>  transpose_0(Matrix<float, 3, 3>  x_0)
{
    Matrix<float, 3, 3>  result_2;
    int r_0 = int(0);
    for(;;)
    {
        if(r_0 < int(3))
        {
        }
        else
        {
            break;
        }
        int c_0 = int(0);
        for(;;)
        {
            if(c_0 < int(3))
            {
            }
            else
            {
                break;
            }
            *_slang_vector_get_element_ptr(((&result_2)->rows + (r_0)), c_0) = _slang_vector_get_element(x_0.rows[c_0], r_0);
            c_0 = c_0 + int(1);
        }
        r_0 = r_0 + int(1);
    }
    return result_2;
}

inline __device__ Matrix<float, 2, 2>  transpose_1(Matrix<float, 2, 2>  x_1)
{
    Matrix<float, 2, 2>  result_3;
    int r_1 = int(0);
    for(;;)
    {
        if(r_1 < int(2))
        {
        }
        else
        {
            break;
        }
        int c_1 = int(0);
        for(;;)
        {
            if(c_1 < int(2))
            {
            }
            else
            {
                break;
            }
            *_slang_vector_get_element_ptr(((&result_3)->rows + (r_1)), c_1) = _slang_vector_get_element(x_1.rows[c_1], r_1);
            c_1 = c_1 + int(1);
        }
        r_1 = r_1 + int(1);
    }
    return result_3;
}

inline __device__ Matrix<float, 3, 3>  normalized_quat_to_rotmat(float4  quat_0)
{
    float x_2 = quat_0.y;
    float x2_0 = x_2 * x_2;
    float y2_0 = quat_0.z * quat_0.z;
    float z2_0 = quat_0.w * quat_0.w;
    float xy_0 = quat_0.y * quat_0.z;
    float xz_0 = quat_0.y * quat_0.w;
    float yz_0 = quat_0.z * quat_0.w;
    float wx_0 = quat_0.x * quat_0.y;
    float wy_0 = quat_0.x * quat_0.z;
    float wz_0 = quat_0.x * quat_0.w;
    return transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_0 + z2_0), 2.0f * (xy_0 + wz_0), 2.0f * (xz_0 - wy_0), 2.0f * (xy_0 - wz_0), 1.0f - 2.0f * (x2_0 + z2_0), 2.0f * (yz_0 + wx_0), 2.0f * (xz_0 + wy_0), 2.0f * (yz_0 - wx_0), 1.0f - 2.0f * (x2_0 + y2_0)));
}

struct DiffPair_matrixx3Cfloatx2C3x2C3x3E_0
{
    Matrix<float, 3, 3>  primal_0;
    Matrix<float, 3, 3>  differential_0;
};

inline __device__ void mul_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * left_0, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * right_0, Matrix<float, 3, 3>  dOut_0)
{
    Matrix<float, 3, 3>  left_d_result_0;
    *&(((&left_d_result_0)->rows + (int(0)))->x) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(0)))->y) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(0)))->z) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(1)))->x) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(1)))->y) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(1)))->z) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(2)))->x) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(2)))->y) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(2)))->z) = 0.0f;
    Matrix<float, 3, 3>  right_d_result_0;
    *&(((&right_d_result_0)->rows + (int(0)))->x) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(0)))->y) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(0)))->z) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(1)))->x) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(1)))->y) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(1)))->z) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(2)))->x) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(2)))->y) = 0.0f;
    *&(((&right_d_result_0)->rows + (int(2)))->z) = 0.0f;
    *&(((&left_d_result_0)->rows + (int(0)))->x) = *&(((&left_d_result_0)->rows + (int(0)))->x) + (*right_0).primal_0.rows[int(0)].x * dOut_0.rows[int(0)].x;
    *&(((&right_d_result_0)->rows + (int(0)))->x) = *&(((&right_d_result_0)->rows + (int(0)))->x) + (*left_0).primal_0.rows[int(0)].x * dOut_0.rows[int(0)].x;
    *&(((&left_d_result_0)->rows + (int(0)))->y) = *&(((&left_d_result_0)->rows + (int(0)))->y) + (*right_0).primal_0.rows[int(1)].x * dOut_0.rows[int(0)].x;
    *&(((&right_d_result_0)->rows + (int(1)))->x) = *&(((&right_d_result_0)->rows + (int(1)))->x) + (*left_0).primal_0.rows[int(0)].y * dOut_0.rows[int(0)].x;
    *&(((&left_d_result_0)->rows + (int(0)))->z) = *&(((&left_d_result_0)->rows + (int(0)))->z) + (*right_0).primal_0.rows[int(2)].x * dOut_0.rows[int(0)].x;
    *&(((&right_d_result_0)->rows + (int(2)))->x) = *&(((&right_d_result_0)->rows + (int(2)))->x) + (*left_0).primal_0.rows[int(0)].z * dOut_0.rows[int(0)].x;
    *&(((&left_d_result_0)->rows + (int(0)))->x) = *&(((&left_d_result_0)->rows + (int(0)))->x) + (*right_0).primal_0.rows[int(0)].y * dOut_0.rows[int(0)].y;
    *&(((&right_d_result_0)->rows + (int(0)))->y) = *&(((&right_d_result_0)->rows + (int(0)))->y) + (*left_0).primal_0.rows[int(0)].x * dOut_0.rows[int(0)].y;
    *&(((&left_d_result_0)->rows + (int(0)))->y) = *&(((&left_d_result_0)->rows + (int(0)))->y) + (*right_0).primal_0.rows[int(1)].y * dOut_0.rows[int(0)].y;
    *&(((&right_d_result_0)->rows + (int(1)))->y) = *&(((&right_d_result_0)->rows + (int(1)))->y) + (*left_0).primal_0.rows[int(0)].y * dOut_0.rows[int(0)].y;
    *&(((&left_d_result_0)->rows + (int(0)))->z) = *&(((&left_d_result_0)->rows + (int(0)))->z) + (*right_0).primal_0.rows[int(2)].y * dOut_0.rows[int(0)].y;
    *&(((&right_d_result_0)->rows + (int(2)))->y) = *&(((&right_d_result_0)->rows + (int(2)))->y) + (*left_0).primal_0.rows[int(0)].z * dOut_0.rows[int(0)].y;
    *&(((&left_d_result_0)->rows + (int(0)))->x) = *&(((&left_d_result_0)->rows + (int(0)))->x) + (*right_0).primal_0.rows[int(0)].z * dOut_0.rows[int(0)].z;
    *&(((&right_d_result_0)->rows + (int(0)))->z) = *&(((&right_d_result_0)->rows + (int(0)))->z) + (*left_0).primal_0.rows[int(0)].x * dOut_0.rows[int(0)].z;
    *&(((&left_d_result_0)->rows + (int(0)))->y) = *&(((&left_d_result_0)->rows + (int(0)))->y) + (*right_0).primal_0.rows[int(1)].z * dOut_0.rows[int(0)].z;
    *&(((&right_d_result_0)->rows + (int(1)))->z) = *&(((&right_d_result_0)->rows + (int(1)))->z) + (*left_0).primal_0.rows[int(0)].y * dOut_0.rows[int(0)].z;
    *&(((&left_d_result_0)->rows + (int(0)))->z) = *&(((&left_d_result_0)->rows + (int(0)))->z) + (*right_0).primal_0.rows[int(2)].z * dOut_0.rows[int(0)].z;
    *&(((&right_d_result_0)->rows + (int(2)))->z) = *&(((&right_d_result_0)->rows + (int(2)))->z) + (*left_0).primal_0.rows[int(0)].z * dOut_0.rows[int(0)].z;
    *&(((&left_d_result_0)->rows + (int(1)))->x) = *&(((&left_d_result_0)->rows + (int(1)))->x) + (*right_0).primal_0.rows[int(0)].x * dOut_0.rows[int(1)].x;
    *&(((&right_d_result_0)->rows + (int(0)))->x) = *&(((&right_d_result_0)->rows + (int(0)))->x) + (*left_0).primal_0.rows[int(1)].x * dOut_0.rows[int(1)].x;
    *&(((&left_d_result_0)->rows + (int(1)))->y) = *&(((&left_d_result_0)->rows + (int(1)))->y) + (*right_0).primal_0.rows[int(1)].x * dOut_0.rows[int(1)].x;
    *&(((&right_d_result_0)->rows + (int(1)))->x) = *&(((&right_d_result_0)->rows + (int(1)))->x) + (*left_0).primal_0.rows[int(1)].y * dOut_0.rows[int(1)].x;
    *&(((&left_d_result_0)->rows + (int(1)))->z) = *&(((&left_d_result_0)->rows + (int(1)))->z) + (*right_0).primal_0.rows[int(2)].x * dOut_0.rows[int(1)].x;
    *&(((&right_d_result_0)->rows + (int(2)))->x) = *&(((&right_d_result_0)->rows + (int(2)))->x) + (*left_0).primal_0.rows[int(1)].z * dOut_0.rows[int(1)].x;
    *&(((&left_d_result_0)->rows + (int(1)))->x) = *&(((&left_d_result_0)->rows + (int(1)))->x) + (*right_0).primal_0.rows[int(0)].y * dOut_0.rows[int(1)].y;
    *&(((&right_d_result_0)->rows + (int(0)))->y) = *&(((&right_d_result_0)->rows + (int(0)))->y) + (*left_0).primal_0.rows[int(1)].x * dOut_0.rows[int(1)].y;
    *&(((&left_d_result_0)->rows + (int(1)))->y) = *&(((&left_d_result_0)->rows + (int(1)))->y) + (*right_0).primal_0.rows[int(1)].y * dOut_0.rows[int(1)].y;
    *&(((&right_d_result_0)->rows + (int(1)))->y) = *&(((&right_d_result_0)->rows + (int(1)))->y) + (*left_0).primal_0.rows[int(1)].y * dOut_0.rows[int(1)].y;
    *&(((&left_d_result_0)->rows + (int(1)))->z) = *&(((&left_d_result_0)->rows + (int(1)))->z) + (*right_0).primal_0.rows[int(2)].y * dOut_0.rows[int(1)].y;
    *&(((&right_d_result_0)->rows + (int(2)))->y) = *&(((&right_d_result_0)->rows + (int(2)))->y) + (*left_0).primal_0.rows[int(1)].z * dOut_0.rows[int(1)].y;
    *&(((&left_d_result_0)->rows + (int(1)))->x) = *&(((&left_d_result_0)->rows + (int(1)))->x) + (*right_0).primal_0.rows[int(0)].z * dOut_0.rows[int(1)].z;
    *&(((&right_d_result_0)->rows + (int(0)))->z) = *&(((&right_d_result_0)->rows + (int(0)))->z) + (*left_0).primal_0.rows[int(1)].x * dOut_0.rows[int(1)].z;
    *&(((&left_d_result_0)->rows + (int(1)))->y) = *&(((&left_d_result_0)->rows + (int(1)))->y) + (*right_0).primal_0.rows[int(1)].z * dOut_0.rows[int(1)].z;
    *&(((&right_d_result_0)->rows + (int(1)))->z) = *&(((&right_d_result_0)->rows + (int(1)))->z) + (*left_0).primal_0.rows[int(1)].y * dOut_0.rows[int(1)].z;
    *&(((&left_d_result_0)->rows + (int(1)))->z) = *&(((&left_d_result_0)->rows + (int(1)))->z) + (*right_0).primal_0.rows[int(2)].z * dOut_0.rows[int(1)].z;
    *&(((&right_d_result_0)->rows + (int(2)))->z) = *&(((&right_d_result_0)->rows + (int(2)))->z) + (*left_0).primal_0.rows[int(1)].z * dOut_0.rows[int(1)].z;
    *&(((&left_d_result_0)->rows + (int(2)))->x) = *&(((&left_d_result_0)->rows + (int(2)))->x) + (*right_0).primal_0.rows[int(0)].x * dOut_0.rows[int(2)].x;
    *&(((&right_d_result_0)->rows + (int(0)))->x) = *&(((&right_d_result_0)->rows + (int(0)))->x) + (*left_0).primal_0.rows[int(2)].x * dOut_0.rows[int(2)].x;
    *&(((&left_d_result_0)->rows + (int(2)))->y) = *&(((&left_d_result_0)->rows + (int(2)))->y) + (*right_0).primal_0.rows[int(1)].x * dOut_0.rows[int(2)].x;
    *&(((&right_d_result_0)->rows + (int(1)))->x) = *&(((&right_d_result_0)->rows + (int(1)))->x) + (*left_0).primal_0.rows[int(2)].y * dOut_0.rows[int(2)].x;
    *&(((&left_d_result_0)->rows + (int(2)))->z) = *&(((&left_d_result_0)->rows + (int(2)))->z) + (*right_0).primal_0.rows[int(2)].x * dOut_0.rows[int(2)].x;
    *&(((&right_d_result_0)->rows + (int(2)))->x) = *&(((&right_d_result_0)->rows + (int(2)))->x) + (*left_0).primal_0.rows[int(2)].z * dOut_0.rows[int(2)].x;
    *&(((&left_d_result_0)->rows + (int(2)))->x) = *&(((&left_d_result_0)->rows + (int(2)))->x) + (*right_0).primal_0.rows[int(0)].y * dOut_0.rows[int(2)].y;
    *&(((&right_d_result_0)->rows + (int(0)))->y) = *&(((&right_d_result_0)->rows + (int(0)))->y) + (*left_0).primal_0.rows[int(2)].x * dOut_0.rows[int(2)].y;
    *&(((&left_d_result_0)->rows + (int(2)))->y) = *&(((&left_d_result_0)->rows + (int(2)))->y) + (*right_0).primal_0.rows[int(1)].y * dOut_0.rows[int(2)].y;
    *&(((&right_d_result_0)->rows + (int(1)))->y) = *&(((&right_d_result_0)->rows + (int(1)))->y) + (*left_0).primal_0.rows[int(2)].y * dOut_0.rows[int(2)].y;
    *&(((&left_d_result_0)->rows + (int(2)))->z) = *&(((&left_d_result_0)->rows + (int(2)))->z) + (*right_0).primal_0.rows[int(2)].y * dOut_0.rows[int(2)].y;
    *&(((&right_d_result_0)->rows + (int(2)))->y) = *&(((&right_d_result_0)->rows + (int(2)))->y) + (*left_0).primal_0.rows[int(2)].z * dOut_0.rows[int(2)].y;
    *&(((&left_d_result_0)->rows + (int(2)))->x) = *&(((&left_d_result_0)->rows + (int(2)))->x) + (*right_0).primal_0.rows[int(0)].z * dOut_0.rows[int(2)].z;
    *&(((&right_d_result_0)->rows + (int(0)))->z) = *&(((&right_d_result_0)->rows + (int(0)))->z) + (*left_0).primal_0.rows[int(2)].x * dOut_0.rows[int(2)].z;
    *&(((&left_d_result_0)->rows + (int(2)))->y) = *&(((&left_d_result_0)->rows + (int(2)))->y) + (*right_0).primal_0.rows[int(1)].z * dOut_0.rows[int(2)].z;
    *&(((&right_d_result_0)->rows + (int(1)))->z) = *&(((&right_d_result_0)->rows + (int(1)))->z) + (*left_0).primal_0.rows[int(2)].y * dOut_0.rows[int(2)].z;
    *&(((&left_d_result_0)->rows + (int(2)))->z) = *&(((&left_d_result_0)->rows + (int(2)))->z) + (*right_0).primal_0.rows[int(2)].z * dOut_0.rows[int(2)].z;
    *&(((&right_d_result_0)->rows + (int(2)))->z) = *&(((&right_d_result_0)->rows + (int(2)))->z) + (*left_0).primal_0.rows[int(2)].z * dOut_0.rows[int(2)].z;
    left_0->primal_0 = (*left_0).primal_0;
    left_0->differential_0 = left_d_result_0;
    right_0->primal_0 = (*right_0).primal_0;
    right_0->differential_0 = right_d_result_0;
    return;
}

inline __device__ Matrix<float, 3, 3>  mul_1(Matrix<float, 3, 3>  left_1, Matrix<float, 3, 3>  right_1)
{
    Matrix<float, 3, 3>  result_4;
    int r_2 = int(0);
    for(;;)
    {
        if(r_2 < int(3))
        {
        }
        else
        {
            break;
        }
        int c_2 = int(0);
        for(;;)
        {
            if(c_2 < int(3))
            {
            }
            else
            {
                break;
            }
            int i_0 = int(0);
            float sum_0 = 0.0f;
            for(;;)
            {
                if(i_0 < int(3))
                {
                }
                else
                {
                    break;
                }
                float sum_1 = sum_0 + _slang_vector_get_element(left_1.rows[r_2], i_0) * _slang_vector_get_element(right_1.rows[i_0], c_2);
                i_0 = i_0 + int(1);
                sum_0 = sum_1;
            }
            *_slang_vector_get_element_ptr(((&result_4)->rows + (r_2)), c_2) = sum_0;
            c_2 = c_2 + int(1);
        }
        r_2 = r_2 + int(1);
    }
    return result_4;
}

inline __device__ void quat_scale_to_covar(float4  quat_1, float3  scale_0, Matrix<float, 3, 3>  * covar_0)
{
    float x_3 = quat_1.y;
    float x2_1 = x_3 * x_3;
    float y2_1 = quat_1.z * quat_1.z;
    float z2_1 = quat_1.w * quat_1.w;
    float xy_1 = quat_1.y * quat_1.z;
    float xz_1 = quat_1.y * quat_1.w;
    float yz_1 = quat_1.z * quat_1.w;
    float wx_1 = quat_1.x * quat_1.y;
    float wy_1 = quat_1.x * quat_1.z;
    float wz_1 = quat_1.x * quat_1.w;
    Matrix<float, 3, 3>  M_0 = mul_1(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_1 + z2_1), 2.0f * (xy_1 + wz_1), 2.0f * (xz_1 - wy_1), 2.0f * (xy_1 - wz_1), 1.0f - 2.0f * (x2_1 + z2_1), 2.0f * (yz_1 + wx_1), 2.0f * (xz_1 + wy_1), 2.0f * (yz_1 - wx_1), 1.0f - 2.0f * (x2_1 + y2_1))), makeMatrix<float, 3, 3> (scale_0.x, 0.0f, 0.0f, 0.0f, scale_0.y, 0.0f, 0.0f, 0.0f, scale_0.z));
    *covar_0 = mul_1(M_0, transpose_0(M_0));
    return;
}

inline __device__ void quat_scale_to_sqrt_covar(float4  quat_2, float3  scale_1, Matrix<float, 3, 3>  * M_1)
{
    float x_4 = quat_2.y;
    float x2_2 = x_4 * x_4;
    float y2_2 = quat_2.z * quat_2.z;
    float z2_2 = quat_2.w * quat_2.w;
    float xy_2 = quat_2.y * quat_2.z;
    float xz_2 = quat_2.y * quat_2.w;
    float yz_2 = quat_2.z * quat_2.w;
    float wx_2 = quat_2.x * quat_2.y;
    float wy_2 = quat_2.x * quat_2.z;
    float wz_2 = quat_2.x * quat_2.w;
    *M_1 = mul_1(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_2 + z2_2), 2.0f * (xy_2 + wz_2), 2.0f * (xz_2 - wy_2), 2.0f * (xy_2 - wz_2), 1.0f - 2.0f * (x2_2 + z2_2), 2.0f * (yz_2 + wx_2), 2.0f * (xz_2 + wy_2), 2.0f * (yz_2 - wx_2), 1.0f - 2.0f * (x2_2 + y2_2))), makeMatrix<float, 3, 3> (scale_1.x, 0.0f, 0.0f, 0.0f, scale_1.y, 0.0f, 0.0f, 0.0f, scale_1.z));
    return;
}

struct DiffPair_vectorx3Cfloatx2C3x3E_0
{
    float3  primal_0;
    float3  differential_0;
};

inline __device__ void _d_mul_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * left_2, DiffPair_vectorx3Cfloatx2C3x3E_0 * right_2, float3  dOut_1)
{
    float _S1 = (*left_2).primal_0.rows[int(0)].x * dOut_1.x;
    Matrix<float, 3, 3>  left_d_result_1;
    *&(((&left_d_result_1)->rows + (int(0)))->x) = (*right_2).primal_0.x * dOut_1.x;
    float sum_2 = _S1 + (*left_2).primal_0.rows[int(1)].x * dOut_1.y;
    *&(((&left_d_result_1)->rows + (int(1)))->x) = (*right_2).primal_0.x * dOut_1.y;
    float sum_3 = sum_2 + (*left_2).primal_0.rows[int(2)].x * dOut_1.z;
    *&(((&left_d_result_1)->rows + (int(2)))->x) = (*right_2).primal_0.x * dOut_1.z;
    float3  right_d_result_1;
    *&((&right_d_result_1)->x) = sum_3;
    float _S2 = (*left_2).primal_0.rows[int(0)].y * dOut_1.x;
    *&(((&left_d_result_1)->rows + (int(0)))->y) = (*right_2).primal_0.y * dOut_1.x;
    float sum_4 = _S2 + (*left_2).primal_0.rows[int(1)].y * dOut_1.y;
    *&(((&left_d_result_1)->rows + (int(1)))->y) = (*right_2).primal_0.y * dOut_1.y;
    float sum_5 = sum_4 + (*left_2).primal_0.rows[int(2)].y * dOut_1.z;
    *&(((&left_d_result_1)->rows + (int(2)))->y) = (*right_2).primal_0.y * dOut_1.z;
    *&((&right_d_result_1)->y) = sum_5;
    float _S3 = (*left_2).primal_0.rows[int(0)].z * dOut_1.x;
    *&(((&left_d_result_1)->rows + (int(0)))->z) = (*right_2).primal_0.z * dOut_1.x;
    float sum_6 = _S3 + (*left_2).primal_0.rows[int(1)].z * dOut_1.y;
    *&(((&left_d_result_1)->rows + (int(1)))->z) = (*right_2).primal_0.z * dOut_1.y;
    float sum_7 = sum_6 + (*left_2).primal_0.rows[int(2)].z * dOut_1.z;
    *&(((&left_d_result_1)->rows + (int(2)))->z) = (*right_2).primal_0.z * dOut_1.z;
    *&((&right_d_result_1)->z) = sum_7;
    left_2->primal_0 = (*left_2).primal_0;
    left_2->differential_0 = left_d_result_1;
    right_2->primal_0 = (*right_2).primal_0;
    right_2->differential_0 = right_d_result_1;
    return;
}

inline __device__ float3  mul_2(Matrix<float, 3, 3>  left_3, float3  right_3)
{
    float3  result_5;
    int i_1 = int(0);
    for(;;)
    {
        if(i_1 < int(3))
        {
        }
        else
        {
            break;
        }
        int j_0 = int(0);
        float sum_8 = 0.0f;
        for(;;)
        {
            if(j_0 < int(3))
            {
            }
            else
            {
                break;
            }
            float sum_9 = sum_8 + _slang_vector_get_element(left_3.rows[i_1], j_0) * _slang_vector_get_element(right_3, j_0);
            j_0 = j_0 + int(1);
            sum_8 = sum_9;
        }
        *_slang_vector_get_element_ptr(&result_5, i_1) = sum_8;
        i_1 = i_1 + int(1);
    }
    return result_5;
}

inline __device__ float3  apply_sqrt_covar_to_vec(float4  quat_3, float3  scale_2, float3  vec_0)
{
    float x_5 = quat_3.y;
    float x2_3 = x_5 * x_5;
    float y2_3 = quat_3.z * quat_3.z;
    float z2_3 = quat_3.w * quat_3.w;
    float xy_3 = quat_3.y * quat_3.z;
    float xz_3 = quat_3.y * quat_3.w;
    float yz_3 = quat_3.z * quat_3.w;
    float wx_3 = quat_3.x * quat_3.y;
    float wy_3 = quat_3.x * quat_3.z;
    float wz_3 = quat_3.x * quat_3.w;
    return mul_2(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_3 + z2_3), 2.0f * (xy_3 + wz_3), 2.0f * (xz_3 - wy_3), 2.0f * (xy_3 - wz_3), 1.0f - 2.0f * (x2_3 + z2_3), 2.0f * (yz_3 + wx_3), 2.0f * (xz_3 + wy_3), 2.0f * (yz_3 - wx_3), 1.0f - 2.0f * (x2_3 + y2_3))), scale_2 * vec_0);
}

inline __device__ float3  apply_covar_to_vec(float4  quat_4, float3  scale_3, float3  vec_1)
{
    float x_6 = quat_4.y;
    float x2_4 = x_6 * x_6;
    float y2_4 = quat_4.z * quat_4.z;
    float z2_4 = quat_4.w * quat_4.w;
    float xy_4 = quat_4.y * quat_4.z;
    float xz_4 = quat_4.y * quat_4.w;
    float yz_4 = quat_4.z * quat_4.w;
    float wx_4 = quat_4.x * quat_4.y;
    float wy_4 = quat_4.x * quat_4.z;
    float wz_4 = quat_4.x * quat_4.w;
    Matrix<float, 3, 3>  M_2 = mul_1(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_4 + z2_4), 2.0f * (xy_4 + wz_4), 2.0f * (xz_4 - wy_4), 2.0f * (xy_4 - wz_4), 1.0f - 2.0f * (x2_4 + z2_4), 2.0f * (yz_4 + wx_4), 2.0f * (xz_4 + wy_4), 2.0f * (yz_4 - wx_4), 1.0f - 2.0f * (x2_4 + y2_4))), makeMatrix<float, 3, 3> (scale_3.x, 0.0f, 0.0f, 0.0f, scale_3.y, 0.0f, 0.0f, 0.0f, scale_3.z));
    return mul_2(mul_1(M_2, transpose_0(M_2)), vec_1);
}

struct DiffPair_float_0
{
    float primal_0;
    float differential_0;
};

inline __device__ DiffPair_float_0 _d_atan2_0(DiffPair_float_0 * dpy_0, DiffPair_float_0 * dpx_0)
{
    float _S4 = dpx_0->primal_0 * dpx_0->primal_0 + dpy_0->primal_0 * dpy_0->primal_0;
    DiffPair_float_0 _S5 = { (F32_atan2((dpy_0->primal_0), (dpx_0->primal_0))), - dpy_0->primal_0 / _S4 * dpx_0->differential_0 + dpx_0->primal_0 / _S4 * dpy_0->differential_0 };
    return _S5;
}

inline __device__ void _d_max_0(DiffPair_float_0 * dpx_1, DiffPair_float_0 * dpy_1, float dOut_2)
{
    DiffPair_float_0 _S6 = *dpx_1;
    float _S7;
    if(((*dpx_1).primal_0) > ((*dpy_1).primal_0))
    {
        _S7 = dOut_2;
    }
    else
    {
        if(((*dpx_1).primal_0) < ((*dpy_1).primal_0))
        {
            _S7 = 0.0f;
        }
        else
        {
            _S7 = 0.5f * dOut_2;
        }
    }
    dpx_1->primal_0 = _S6.primal_0;
    dpx_1->differential_0 = _S7;
    DiffPair_float_0 _S8 = *dpy_1;
    if(((*dpy_1).primal_0) > (_S6.primal_0))
    {
        _S7 = dOut_2;
    }
    else
    {
        if(((*dpy_1).primal_0) < ((*dpx_1).primal_0))
        {
            _S7 = 0.0f;
        }
        else
        {
            _S7 = 0.5f * dOut_2;
        }
    }
    dpy_1->primal_0 = _S8.primal_0;
    dpy_1->differential_0 = _S7;
    return;
}

inline __device__ void _d_sqrt_0(DiffPair_float_0 * dpx_2, float dOut_3)
{
    float _S9 = 0.5f / (F32_sqrt(((F32_max((1.00000001168609742e-07f), ((*dpx_2).primal_0)))))) * dOut_3;
    dpx_2->primal_0 = (*dpx_2).primal_0;
    dpx_2->differential_0 = _S9;
    return;
}

inline __device__ DiffPair_float_0 _d_sqrt_1(DiffPair_float_0 * dpx_3)
{
    DiffPair_float_0 _S10 = { (F32_sqrt((dpx_3->primal_0))), 0.5f / (F32_sqrt(((F32_max((1.00000001168609742e-07f), (dpx_3->primal_0)))))) * dpx_3->differential_0 };
    return _S10;
}

struct DiffPair_vectorx3Cfloatx2C2x3E_0
{
    float2  primal_0;
    float2  differential_0;
};

inline __device__ void _d_dot_0(DiffPair_vectorx3Cfloatx2C2x3E_0 * dpx_4, DiffPair_vectorx3Cfloatx2C2x3E_0 * dpy_2, float dOut_4)
{
    float2  x_d_result_0;
    *&((&x_d_result_0)->x) = (*dpy_2).primal_0.x * dOut_4;
    float2  y_d_result_0;
    *&((&y_d_result_0)->x) = (*dpx_4).primal_0.x * dOut_4;
    *&((&x_d_result_0)->y) = (*dpy_2).primal_0.y * dOut_4;
    *&((&y_d_result_0)->y) = (*dpx_4).primal_0.y * dOut_4;
    dpx_4->primal_0 = (*dpx_4).primal_0;
    dpx_4->differential_0 = x_d_result_0;
    dpy_2->primal_0 = (*dpy_2).primal_0;
    dpy_2->differential_0 = y_d_result_0;
    return;
}

inline __device__ void _d_dot_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpx_5, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpy_3, float dOut_5)
{
    float3  x_d_result_1;
    *&((&x_d_result_1)->x) = (*dpy_3).primal_0.x * dOut_5;
    float3  y_d_result_1;
    *&((&y_d_result_1)->x) = (*dpx_5).primal_0.x * dOut_5;
    *&((&x_d_result_1)->y) = (*dpy_3).primal_0.y * dOut_5;
    *&((&y_d_result_1)->y) = (*dpx_5).primal_0.y * dOut_5;
    *&((&x_d_result_1)->z) = (*dpy_3).primal_0.z * dOut_5;
    *&((&y_d_result_1)->z) = (*dpx_5).primal_0.z * dOut_5;
    dpx_5->primal_0 = (*dpx_5).primal_0;
    dpx_5->differential_0 = x_d_result_1;
    dpy_3->primal_0 = (*dpy_3).primal_0;
    dpy_3->differential_0 = y_d_result_1;
    return;
}

inline __device__ float dot_0(float2  x_7, float2  y_0)
{
    int i_2 = int(0);
    float result_6 = 0.0f;
    for(;;)
    {
        if(i_2 < int(2))
        {
        }
        else
        {
            break;
        }
        float result_7 = result_6 + _slang_vector_get_element(x_7, i_2) * _slang_vector_get_element(y_0, i_2);
        i_2 = i_2 + int(1);
        result_6 = result_7;
    }
    return result_6;
}

inline __device__ float dot_1(float3  x_8, float3  y_1)
{
    int i_3 = int(0);
    float result_8 = 0.0f;
    for(;;)
    {
        if(i_3 < int(3))
        {
        }
        else
        {
            break;
        }
        float result_9 = result_8 + _slang_vector_get_element(x_8, i_3) * _slang_vector_get_element(y_1, i_3);
        i_3 = i_3 + int(1);
        result_8 = result_9;
    }
    return result_8;
}

inline __device__ float dot_2(float4  x_9, float4  y_2)
{
    int i_4 = int(0);
    float result_10 = 0.0f;
    for(;;)
    {
        if(i_4 < int(4))
        {
        }
        else
        {
            break;
        }
        float result_11 = result_10 + _slang_vector_get_element(x_9, i_4) * _slang_vector_get_element(y_2, i_4);
        i_4 = i_4 + int(1);
        result_10 = result_11;
    }
    return result_10;
}

inline __device__ float length_0(float2  x_10)
{
    return (F32_sqrt((dot_0(x_10, x_10))));
}

inline __device__ float length_1(float3  x_11)
{
    return (F32_sqrt((dot_1(x_11, x_11))));
}

inline __device__ float length_2(float4  x_12)
{
    return (F32_sqrt((dot_2(x_12, x_12))));
}

inline __device__ bool equirect_proj_nav(float3  p_view_0, float4  intrins_0, float2  * uv_0)
{
    *uv_0 = make_float2 (intrins_0.x * (F32_atan2((p_view_0.x), (p_view_0.z))) + intrins_0.z, intrins_0.y * (F32_atan2((p_view_0.y), (length_0(float2 {p_view_0.x, p_view_0.z})))) + intrins_0.w);
    return true;
}

inline __device__ DiffPair_float_0 s_fwd_length_impl_0(DiffPair_vectorx3Cfloatx2C2x3E_0 * dpx_6)
{
    float _S11 = *&((&dpx_6->differential_0)->x) * *&((&dpx_6->primal_0)->x);
    float _S12 = *&((&dpx_6->differential_0)->y) * *&((&dpx_6->primal_0)->y);
    float s_diff_len_0 = _S11 + _S11 + (_S12 + _S12);
    DiffPair_float_0 _S13;
    (&_S13)->primal_0 = *&((&dpx_6->primal_0)->x) * *&((&dpx_6->primal_0)->x) + *&((&dpx_6->primal_0)->y) * *&((&dpx_6->primal_0)->y);
    (&_S13)->differential_0 = s_diff_len_0;
    DiffPair_float_0 _S14 = _d_sqrt_1(&_S13);
    DiffPair_float_0 _S15 = { _S14.primal_0, _S14.differential_0 };
    return _S15;
}

inline __device__ Matrix<float, 2, 3>  equirect_proj_jac(float3  p_view_1, float4  intrins_1)
{
    float _S16 = p_view_1.x;
    float _S17 = p_view_1.z;
    DiffPair_float_0 _S18;
    (&_S18)->primal_0 = _S16;
    (&_S18)->differential_0 = 1.0f;
    DiffPair_float_0 _S19;
    (&_S19)->primal_0 = _S17;
    (&_S19)->differential_0 = 0.0f;
    DiffPair_float_0 _S20 = _d_atan2_0(&_S18, &_S19);
    float _S21 = p_view_1.y;
    float2  _S22 = float2 {p_view_1.x, p_view_1.z};
    float2  _S23 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S24;
    (&_S24)->primal_0 = _S22;
    (&_S24)->differential_0 = _S23;
    DiffPair_float_0 _S25 = s_fwd_length_impl_0(&_S24);
    DiffPair_float_0 _S26;
    (&_S26)->primal_0 = _S21;
    (&_S26)->differential_0 = 0.0f;
    DiffPair_float_0 _S27;
    (&_S27)->primal_0 = _S25.primal_0;
    (&_S27)->differential_0 = _S25.differential_0;
    DiffPair_float_0 _S28 = _d_atan2_0(&_S26, &_S27);
    float fx_0 = intrins_1.x;
    float fy_0 = intrins_1.y;
    float _S29 = _S28.differential_0 * fy_0;
    Matrix<float, 2, 3>  J_0;
    *&(((&J_0)->rows + (int(0)))->x) = _S20.differential_0 * fx_0;
    *&(((&J_0)->rows + (int(1)))->x) = _S29;
    DiffPair_float_0 _S30;
    (&_S30)->primal_0 = _S16;
    (&_S30)->differential_0 = 0.0f;
    DiffPair_float_0 _S31;
    (&_S31)->primal_0 = _S17;
    (&_S31)->differential_0 = 0.0f;
    DiffPair_float_0 _S32 = _d_atan2_0(&_S30, &_S31);
    float2  _S33 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S34;
    (&_S34)->primal_0 = _S22;
    (&_S34)->differential_0 = _S33;
    DiffPair_float_0 _S35 = s_fwd_length_impl_0(&_S34);
    DiffPair_float_0 _S36;
    (&_S36)->primal_0 = _S21;
    (&_S36)->differential_0 = 1.0f;
    DiffPair_float_0 _S37;
    (&_S37)->primal_0 = _S35.primal_0;
    (&_S37)->differential_0 = _S35.differential_0;
    DiffPair_float_0 _S38 = _d_atan2_0(&_S36, &_S37);
    float _S39 = _S38.differential_0 * fy_0;
    *&(((&J_0)->rows + (int(0)))->y) = _S32.differential_0 * fx_0;
    *&(((&J_0)->rows + (int(1)))->y) = _S39;
    DiffPair_float_0 _S40;
    (&_S40)->primal_0 = _S16;
    (&_S40)->differential_0 = 0.0f;
    DiffPair_float_0 _S41;
    (&_S41)->primal_0 = _S17;
    (&_S41)->differential_0 = 1.0f;
    DiffPair_float_0 _S42 = _d_atan2_0(&_S40, &_S41);
    float2  _S43 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S44;
    (&_S44)->primal_0 = _S22;
    (&_S44)->differential_0 = _S43;
    DiffPair_float_0 _S45 = s_fwd_length_impl_0(&_S44);
    DiffPair_float_0 _S46;
    (&_S46)->primal_0 = _S21;
    (&_S46)->differential_0 = 0.0f;
    DiffPair_float_0 _S47;
    (&_S47)->primal_0 = _S45.primal_0;
    (&_S47)->differential_0 = _S45.differential_0;
    DiffPair_float_0 _S48 = _d_atan2_0(&_S46, &_S47);
    float _S49 = _S48.differential_0 * fy_0;
    *&(((&J_0)->rows + (int(0)))->z) = _S42.differential_0 * fx_0;
    *&(((&J_0)->rows + (int(1)))->z) = _S49;
    return J_0;
}

inline __device__ float determinant_0(Matrix<float, 2, 2>  m_0)
{
    return m_0.rows[int(0)].x * m_0.rows[int(1)].y - m_0.rows[int(0)].y * m_0.rows[int(1)].x;
}

inline __device__ void _d_min_0(DiffPair_float_0 * dpx_7, DiffPair_float_0 * dpy_4, float dOut_6)
{
    DiffPair_float_0 _S50 = *dpx_7;
    float _S51;
    if(((*dpx_7).primal_0) < ((*dpy_4).primal_0))
    {
        _S51 = dOut_6;
    }
    else
    {
        if(((*dpx_7).primal_0) > ((*dpy_4).primal_0))
        {
            _S51 = 0.0f;
        }
        else
        {
            _S51 = 0.5f * dOut_6;
        }
    }
    dpx_7->primal_0 = _S50.primal_0;
    dpx_7->differential_0 = _S51;
    DiffPair_float_0 _S52 = *dpy_4;
    if(((*dpy_4).primal_0) < (_S50.primal_0))
    {
        _S51 = dOut_6;
    }
    else
    {
        if(((*dpy_4).primal_0) > ((*dpx_7).primal_0))
        {
            _S51 = 0.0f;
        }
        else
        {
            _S51 = 0.5f * dOut_6;
        }
    }
    dpy_4->primal_0 = _S52.primal_0;
    dpy_4->differential_0 = _S51;
    return;
}

inline __device__ bool is_valid_distortion_none(float2  uv_1, FixedArray<float, 1>  dist_coeffs_0)
{
    return true;
}

inline __device__ float2  DistNone_distort_0(float2  uv_2, FixedArray<float, 1>  * coeffs_0)
{
    return uv_2;
}

inline __device__ bool persp_proj_nav_none(float3  p_view_2, float4  intrins_2, FixedArray<float, 1>  dist_coeffs_1, float2  * uv_3)
{
    bool _S53;
    for(;;)
    {
        float2  _S54 = float2 {p_view_2.x, p_view_2.y};
        float _S55 = p_view_2.z;
        float2  uv0_0 = _S54 / make_float2 (_S55);
        bool _S56 = _S55 < 0.0f;
        if(_S56)
        {
            *uv_3 = uv0_0;
            _S53 = false;
            break;
        }
        float2  uv_4 = _S54 / make_float2 (_S55);
        FixedArray<float, 1>  _S57 = dist_coeffs_1;
        float2  _S58 = DistNone_distort_0(uv_4, &_S57);
        *uv_3 = make_float2 (intrins_2.x * _S58.x + intrins_2.z, intrins_2.y * _S58.y + intrins_2.w);
        _S53 = true;
        break;
    }
    return _S53;
}

inline __device__ bool fisheye_proj_nav_none(float3  p_view_3, float4  intrins_3, FixedArray<float, 1>  dist_coeffs_2, float2  * uv_5)
{
    float2  _S59 = float2 {p_view_3.x, p_view_3.y};
    float r_3 = length_0(_S59);
    float _S60 = p_view_3.z;
    float theta_0 = (F32_atan2((r_3), (_S60)));
    float k_0;
    if(theta_0 < 0.00100000004749745f)
    {
        k_0 = (1.0f - theta_0 * theta_0 / 3.0f) / _S60;
    }
    else
    {
        k_0 = theta_0 / r_3;
    }
    float2  _S61 = _S59 * make_float2 (k_0);
    FixedArray<float, 1>  _S62 = dist_coeffs_2;
    float2  _S63 = DistNone_distort_0(_S61, &_S62);
    *uv_5 = make_float2 (intrins_3.x * _S63.x + intrins_3.z, intrins_3.y * _S63.y + intrins_3.w);
    return true;
}

inline __device__ DiffPair_float_0 _d_sin_0(DiffPair_float_0 * dpx_8)
{
    DiffPair_float_0 _S64 = { (F32_sin((dpx_8->primal_0))), (F32_cos((dpx_8->primal_0))) * dpx_8->differential_0 };
    return _S64;
}

inline __device__ bool equisolid_proj_nav_none(float3  p_view_4, float4  intrins_4, FixedArray<float, 1>  dist_coeffs_3, float2  * uv_6)
{
    float2  _S65 = float2 {p_view_4.x, p_view_4.y};
    float r_4 = length_0(_S65);
    float _S66 = p_view_4.z;
    float theta_1 = (F32_atan2((r_4), (_S66)));
    float k_1;
    if(r_4 < 9.99999997475242708e-07f)
    {
        k_1 = (1.0f - theta_1 * theta_1 / 24.0f) / _S66;
    }
    else
    {
        k_1 = 2.0f * (F32_sin((0.5f * theta_1))) / r_4;
    }
    float2  _S67 = _S65 * make_float2 (k_1);
    FixedArray<float, 1>  _S68 = dist_coeffs_3;
    float2  _S69 = DistNone_distort_0(_S67, &_S68);
    *uv_6 = make_float2 (intrins_4.x * _S69.x + intrins_4.z, intrins_4.y * _S69.y + intrins_4.w);
    return true;
}

inline __device__ DiffPair_vectorx3Cfloatx2C2x3E_0 s_fwd_DistNone_distort_0(DiffPair_vectorx3Cfloatx2C2x3E_0 * dpuv_0, FixedArray<float, 1>  * coeffs_1)
{
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S70 = { dpuv_0->primal_0, dpuv_0->differential_0 };
    return _S70;
}

inline __device__ Matrix<float, 2, 3>  persp_proj_jac_none(float3  p_view_5, float4  intrins_5, FixedArray<float, 1>  dist_coeffs_4)
{
    float2  _S71 = float2 {p_view_5.x, p_view_5.y};
    float _S72 = p_view_5.z;
    float2  _S73 = _S71 * make_float2 (0.0f);
    float _S74 = _S72 * _S72;
    float2  s_diff_uv_0 = (make_float2 (1.0f, 0.0f) * make_float2 (_S72) - _S73) / make_float2 (_S74);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S75;
    (&_S75)->primal_0 = _S71 / make_float2 (_S72);
    (&_S75)->differential_0 = s_diff_uv_0;
    FixedArray<float, 1>  _S76 = dist_coeffs_4;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S77 = s_fwd_DistNone_distort_0(&_S75, &_S76);
    float fx_1 = intrins_5.x;
    float fy_1 = intrins_5.y;
    float _S78 = _S77.differential_0.y * fy_1;
    Matrix<float, 2, 3>  J_1;
    *&(((&J_1)->rows + (int(0)))->x) = _S77.differential_0.x * fx_1;
    *&(((&J_1)->rows + (int(1)))->x) = _S78;
    float2  s_diff_uv_1 = (make_float2 (0.0f, 1.0f) * make_float2 (_S72) - _S73) / make_float2 (_S74);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S79;
    (&_S79)->primal_0 = _S71 / make_float2 (_S72);
    (&_S79)->differential_0 = s_diff_uv_1;
    FixedArray<float, 1>  _S80 = dist_coeffs_4;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S81 = s_fwd_DistNone_distort_0(&_S79, &_S80);
    float _S82 = _S81.differential_0.y * fy_1;
    *&(((&J_1)->rows + (int(0)))->y) = _S81.differential_0.x * fx_1;
    *&(((&J_1)->rows + (int(1)))->y) = _S82;
    float2  s_diff_uv_2 = (make_float2 (0.0f, 0.0f) * make_float2 (_S72) - _S71) / make_float2 (_S74);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S83;
    (&_S83)->primal_0 = _S71 / make_float2 (_S72);
    (&_S83)->differential_0 = s_diff_uv_2;
    FixedArray<float, 1>  _S84 = dist_coeffs_4;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S85 = s_fwd_DistNone_distort_0(&_S83, &_S84);
    float _S86 = _S85.differential_0.y * fy_1;
    *&(((&J_1)->rows + (int(0)))->z) = _S85.differential_0.x * fx_1;
    *&(((&J_1)->rows + (int(1)))->z) = _S86;
    return J_1;
}

inline __device__ Matrix<float, 2, 3>  fisheye_proj_jac_none(float3  p_view_6, float4  intrins_6, FixedArray<float, 1>  dist_coeffs_5)
{
    Matrix<float, 2, 3>  J_2;
    float2  _S87 = float2 {p_view_6.x, p_view_6.y};
    float2  _S88 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S89;
    (&_S89)->primal_0 = _S87;
    (&_S89)->differential_0 = _S88;
    DiffPair_float_0 _S90 = s_fwd_length_impl_0(&_S89);
    float _S91 = p_view_6.z;
    DiffPair_float_0 _S92;
    (&_S92)->primal_0 = _S90.primal_0;
    (&_S92)->differential_0 = _S90.differential_0;
    DiffPair_float_0 _S93;
    (&_S93)->primal_0 = _S91;
    (&_S93)->differential_0 = 0.0f;
    DiffPair_float_0 _S94 = _d_atan2_0(&_S92, &_S93);
    float k_2;
    float s_diff_k_0;
    if((_S94.primal_0) < 0.00100000004749745f)
    {
        float _S95 = _S94.differential_0 * _S94.primal_0;
        float _S96 = 1.0f - _S94.primal_0 * _S94.primal_0 / 3.0f;
        float _S97 = ((0.0f - (_S95 + _S95) * 0.3333333432674408f) * _S91 - _S96 * 0.0f) / (_S91 * _S91);
        k_2 = _S96 / _S91;
        s_diff_k_0 = _S97;
    }
    else
    {
        float _S98 = (_S94.differential_0 * _S90.primal_0 - _S94.primal_0 * _S90.differential_0) / (_S90.primal_0 * _S90.primal_0);
        k_2 = _S94.primal_0 / _S90.primal_0;
        s_diff_k_0 = _S98;
    }
    float2  _S99 = _S87 * make_float2 (k_2);
    float2  _S100 = _S88 * make_float2 (k_2) + make_float2 (s_diff_k_0) * _S87;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S101;
    (&_S101)->primal_0 = _S99;
    (&_S101)->differential_0 = _S100;
    FixedArray<float, 1>  _S102 = dist_coeffs_5;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S103 = s_fwd_DistNone_distort_0(&_S101, &_S102);
    float fx_2 = intrins_6.x;
    float fy_2 = intrins_6.y;
    float _S104 = _S103.differential_0.y * fy_2;
    *&(((&J_2)->rows + (int(0)))->x) = _S103.differential_0.x * fx_2;
    *&(((&J_2)->rows + (int(1)))->x) = _S104;
    float2  _S105 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S106;
    (&_S106)->primal_0 = _S87;
    (&_S106)->differential_0 = _S105;
    DiffPair_float_0 _S107 = s_fwd_length_impl_0(&_S106);
    DiffPair_float_0 _S108;
    (&_S108)->primal_0 = _S107.primal_0;
    (&_S108)->differential_0 = _S107.differential_0;
    DiffPair_float_0 _S109;
    (&_S109)->primal_0 = _S91;
    (&_S109)->differential_0 = 0.0f;
    DiffPair_float_0 _S110 = _d_atan2_0(&_S108, &_S109);
    if((_S110.primal_0) < 0.00100000004749745f)
    {
        float _S111 = _S110.differential_0 * _S110.primal_0;
        float _S112 = 1.0f - _S110.primal_0 * _S110.primal_0 / 3.0f;
        float _S113 = ((0.0f - (_S111 + _S111) * 0.3333333432674408f) * _S91 - _S112 * 0.0f) / (_S91 * _S91);
        k_2 = _S112 / _S91;
        s_diff_k_0 = _S113;
    }
    else
    {
        float _S114 = (_S110.differential_0 * _S107.primal_0 - _S110.primal_0 * _S107.differential_0) / (_S107.primal_0 * _S107.primal_0);
        k_2 = _S110.primal_0 / _S107.primal_0;
        s_diff_k_0 = _S114;
    }
    float2  _S115 = _S87 * make_float2 (k_2);
    float2  _S116 = _S105 * make_float2 (k_2) + make_float2 (s_diff_k_0) * _S87;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S117;
    (&_S117)->primal_0 = _S115;
    (&_S117)->differential_0 = _S116;
    FixedArray<float, 1>  _S118 = dist_coeffs_5;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S119 = s_fwd_DistNone_distort_0(&_S117, &_S118);
    float _S120 = _S119.differential_0.y * fy_2;
    *&(((&J_2)->rows + (int(0)))->y) = _S119.differential_0.x * fx_2;
    *&(((&J_2)->rows + (int(1)))->y) = _S120;
    float2  _S121 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S122;
    (&_S122)->primal_0 = _S87;
    (&_S122)->differential_0 = _S121;
    DiffPair_float_0 _S123 = s_fwd_length_impl_0(&_S122);
    DiffPair_float_0 _S124;
    (&_S124)->primal_0 = _S123.primal_0;
    (&_S124)->differential_0 = _S123.differential_0;
    DiffPair_float_0 _S125;
    (&_S125)->primal_0 = _S91;
    (&_S125)->differential_0 = 1.0f;
    DiffPair_float_0 _S126 = _d_atan2_0(&_S124, &_S125);
    if((_S126.primal_0) < 0.00100000004749745f)
    {
        float _S127 = _S126.differential_0 * _S126.primal_0;
        float _S128 = 1.0f - _S126.primal_0 * _S126.primal_0 / 3.0f;
        float _S129 = ((0.0f - (_S127 + _S127) * 0.3333333432674408f) * _S91 - _S128) / (_S91 * _S91);
        k_2 = _S128 / _S91;
        s_diff_k_0 = _S129;
    }
    else
    {
        float _S130 = (_S126.differential_0 * _S123.primal_0 - _S126.primal_0 * _S123.differential_0) / (_S123.primal_0 * _S123.primal_0);
        k_2 = _S126.primal_0 / _S123.primal_0;
        s_diff_k_0 = _S130;
    }
    float2  _S131 = _S87 * make_float2 (k_2);
    float2  _S132 = _S121 * make_float2 (k_2) + make_float2 (s_diff_k_0) * _S87;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S133;
    (&_S133)->primal_0 = _S131;
    (&_S133)->differential_0 = _S132;
    FixedArray<float, 1>  _S134 = dist_coeffs_5;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S135 = s_fwd_DistNone_distort_0(&_S133, &_S134);
    float _S136 = _S135.differential_0.y * fy_2;
    *&(((&J_2)->rows + (int(0)))->z) = _S135.differential_0.x * fx_2;
    *&(((&J_2)->rows + (int(1)))->z) = _S136;
    return J_2;
}

inline __device__ Matrix<float, 2, 3>  equisolid_proj_jac_none(float3  p_view_7, float4  intrins_7, FixedArray<float, 1>  dist_coeffs_6)
{
    Matrix<float, 2, 3>  J_3;
    float2  _S137 = float2 {p_view_7.x, p_view_7.y};
    float2  _S138 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S139;
    (&_S139)->primal_0 = _S137;
    (&_S139)->differential_0 = _S138;
    DiffPair_float_0 _S140 = s_fwd_length_impl_0(&_S139);
    float _S141 = p_view_7.z;
    DiffPair_float_0 _S142;
    (&_S142)->primal_0 = _S140.primal_0;
    (&_S142)->differential_0 = _S140.differential_0;
    DiffPair_float_0 _S143;
    (&_S143)->primal_0 = _S141;
    (&_S143)->differential_0 = 0.0f;
    DiffPair_float_0 _S144 = _d_atan2_0(&_S142, &_S143);
    float k_3;
    float s_diff_k_1;
    if((_S140.primal_0) < 9.99999997475242708e-07f)
    {
        float _S145 = _S144.differential_0 * _S144.primal_0;
        float _S146 = 1.0f - _S144.primal_0 * _S144.primal_0 / 24.0f;
        float _S147 = ((0.0f - (_S145 + _S145) * 0.0416666679084301f) * _S141 - _S146 * 0.0f) / (_S141 * _S141);
        k_3 = _S146 / _S141;
        s_diff_k_1 = _S147;
    }
    else
    {
        float _S148 = _S144.differential_0 * 0.5f;
        DiffPair_float_0 _S149;
        (&_S149)->primal_0 = 0.5f * _S144.primal_0;
        (&_S149)->differential_0 = _S148;
        DiffPair_float_0 _S150 = _d_sin_0(&_S149);
        float _S151 = 2.0f * _S150.primal_0;
        float _S152 = (_S150.differential_0 * 2.0f * _S140.primal_0 - _S151 * _S140.differential_0) / (_S140.primal_0 * _S140.primal_0);
        k_3 = _S151 / _S140.primal_0;
        s_diff_k_1 = _S152;
    }
    float2  _S153 = _S137 * make_float2 (k_3);
    float2  _S154 = _S138 * make_float2 (k_3) + make_float2 (s_diff_k_1) * _S137;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S155;
    (&_S155)->primal_0 = _S153;
    (&_S155)->differential_0 = _S154;
    FixedArray<float, 1>  _S156 = dist_coeffs_6;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S157 = s_fwd_DistNone_distort_0(&_S155, &_S156);
    float fx_3 = intrins_7.x;
    float fy_3 = intrins_7.y;
    float _S158 = _S157.differential_0.y * fy_3;
    *&(((&J_3)->rows + (int(0)))->x) = _S157.differential_0.x * fx_3;
    *&(((&J_3)->rows + (int(1)))->x) = _S158;
    float2  _S159 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S160;
    (&_S160)->primal_0 = _S137;
    (&_S160)->differential_0 = _S159;
    DiffPair_float_0 _S161 = s_fwd_length_impl_0(&_S160);
    DiffPair_float_0 _S162;
    (&_S162)->primal_0 = _S161.primal_0;
    (&_S162)->differential_0 = _S161.differential_0;
    DiffPair_float_0 _S163;
    (&_S163)->primal_0 = _S141;
    (&_S163)->differential_0 = 0.0f;
    DiffPair_float_0 _S164 = _d_atan2_0(&_S162, &_S163);
    if((_S161.primal_0) < 9.99999997475242708e-07f)
    {
        float _S165 = _S164.differential_0 * _S164.primal_0;
        float _S166 = 1.0f - _S164.primal_0 * _S164.primal_0 / 24.0f;
        float _S167 = ((0.0f - (_S165 + _S165) * 0.0416666679084301f) * _S141 - _S166 * 0.0f) / (_S141 * _S141);
        k_3 = _S166 / _S141;
        s_diff_k_1 = _S167;
    }
    else
    {
        float _S168 = _S164.differential_0 * 0.5f;
        DiffPair_float_0 _S169;
        (&_S169)->primal_0 = 0.5f * _S164.primal_0;
        (&_S169)->differential_0 = _S168;
        DiffPair_float_0 _S170 = _d_sin_0(&_S169);
        float _S171 = 2.0f * _S170.primal_0;
        float _S172 = (_S170.differential_0 * 2.0f * _S161.primal_0 - _S171 * _S161.differential_0) / (_S161.primal_0 * _S161.primal_0);
        k_3 = _S171 / _S161.primal_0;
        s_diff_k_1 = _S172;
    }
    float2  _S173 = _S137 * make_float2 (k_3);
    float2  _S174 = _S159 * make_float2 (k_3) + make_float2 (s_diff_k_1) * _S137;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S175;
    (&_S175)->primal_0 = _S173;
    (&_S175)->differential_0 = _S174;
    FixedArray<float, 1>  _S176 = dist_coeffs_6;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S177 = s_fwd_DistNone_distort_0(&_S175, &_S176);
    float _S178 = _S177.differential_0.y * fy_3;
    *&(((&J_3)->rows + (int(0)))->y) = _S177.differential_0.x * fx_3;
    *&(((&J_3)->rows + (int(1)))->y) = _S178;
    float2  _S179 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S180;
    (&_S180)->primal_0 = _S137;
    (&_S180)->differential_0 = _S179;
    DiffPair_float_0 _S181 = s_fwd_length_impl_0(&_S180);
    DiffPair_float_0 _S182;
    (&_S182)->primal_0 = _S181.primal_0;
    (&_S182)->differential_0 = _S181.differential_0;
    DiffPair_float_0 _S183;
    (&_S183)->primal_0 = _S141;
    (&_S183)->differential_0 = 1.0f;
    DiffPair_float_0 _S184 = _d_atan2_0(&_S182, &_S183);
    if((_S181.primal_0) < 9.99999997475242708e-07f)
    {
        float _S185 = _S184.differential_0 * _S184.primal_0;
        float _S186 = 1.0f - _S184.primal_0 * _S184.primal_0 / 24.0f;
        float _S187 = ((0.0f - (_S185 + _S185) * 0.0416666679084301f) * _S141 - _S186) / (_S141 * _S141);
        k_3 = _S186 / _S141;
        s_diff_k_1 = _S187;
    }
    else
    {
        float _S188 = _S184.differential_0 * 0.5f;
        DiffPair_float_0 _S189;
        (&_S189)->primal_0 = 0.5f * _S184.primal_0;
        (&_S189)->differential_0 = _S188;
        DiffPair_float_0 _S190 = _d_sin_0(&_S189);
        float _S191 = 2.0f * _S190.primal_0;
        float _S192 = (_S190.differential_0 * 2.0f * _S181.primal_0 - _S191 * _S181.differential_0) / (_S181.primal_0 * _S181.primal_0);
        k_3 = _S191 / _S181.primal_0;
        s_diff_k_1 = _S192;
    }
    float2  _S193 = _S137 * make_float2 (k_3);
    float2  _S194 = _S179 * make_float2 (k_3) + make_float2 (s_diff_k_1) * _S137;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S195;
    (&_S195)->primal_0 = _S193;
    (&_S195)->differential_0 = _S194;
    FixedArray<float, 1>  _S196 = dist_coeffs_6;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S197 = s_fwd_DistNone_distort_0(&_S195, &_S196);
    float _S198 = _S197.differential_0.y * fy_3;
    *&(((&J_3)->rows + (int(0)))->z) = _S197.differential_0.x * fx_3;
    *&(((&J_3)->rows + (int(1)))->z) = _S198;
    return J_3;
}

inline __device__ float2  distort_point_none(float2  uv_7, int camera_model_0, FixedArray<float, 1>  dist_coeffs_7)
{
    float2  _S199;
    for(;;)
    {
        if(camera_model_0 == int(3))
        {
            _S199 = uv_7;
            break;
        }
        float k_4;
        if(camera_model_0 == int(1))
        {
            float r_5 = length_0(uv_7);
            float theta_2 = (F32_atan((r_5)));
            if(r_5 < 0.00100000004749745f)
            {
                k_4 = 1.0f - theta_2 * theta_2 / 6.0f;
            }
            else
            {
                k_4 = theta_2 / r_5;
            }
            _S199 = uv_7 * make_float2 (k_4);
        }
        else
        {
            if(camera_model_0 == int(2))
            {
                float r_6 = length_0(uv_7);
                float theta_3 = (F32_atan((r_6)));
                if(r_6 < 0.00100000004749745f)
                {
                    k_4 = 1.0f - theta_3 * theta_3 / 24.0f;
                }
                else
                {
                    k_4 = 2.0f * (F32_sin((0.5f * theta_3))) / r_6;
                }
                _S199 = uv_7 * make_float2 (k_4);
            }
            else
            {
                _S199 = uv_7;
            }
        }
        FixedArray<float, 1>  _S200 = dist_coeffs_7;
        float2  _S201 = DistNone_distort_0(_S199, &_S200);
        _S199 = _S201;
        break;
    }
    return _S199;
}

inline __device__ bool undistort_point_0(float2  uv_8, FixedArray<float, 1>  * dist_coeffs_8, int maxiter_0, float2  * uv_undist_0)
{
    *uv_undist_0 = uv_8;
    return true;
}

inline __device__ float2  DistOpenCV_distort_0(float2  uv_9, FixedArray<float, 4>  * coeffs_2)
{
    float u_0 = uv_9.x;
    float v_0 = uv_9.y;
    float r2_0 = u_0 * u_0 + v_0 * v_0;
    return uv_9 * make_float2 (1.0f + r2_0 * ((*coeffs_2)[int(0)] + r2_0 * (*coeffs_2)[int(1)])) + make_float2 (2.0f * (*coeffs_2)[int(2)] * u_0 * v_0 + (*coeffs_2)[int(3)] * (r2_0 + 2.0f * u_0 * u_0), 2.0f * (*coeffs_2)[int(3)] * u_0 * v_0 + (*coeffs_2)[int(2)] * (r2_0 + 2.0f * v_0 * v_0));
}

inline __device__ DiffPair_vectorx3Cfloatx2C2x3E_0 s_fwd_DistOpenCV_distort_0(DiffPair_vectorx3Cfloatx2C2x3E_0 * dpuv_1, FixedArray<float, 4>  * coeffs_3)
{
    float u_1 = dpuv_1->primal_0.x;
    float s_diff_u_0 = dpuv_1->differential_0.x;
    float v_1 = dpuv_1->primal_0.y;
    float s_diff_v_0 = dpuv_1->differential_0.y;
    float _S202 = s_diff_u_0 * u_1;
    float _S203 = s_diff_v_0 * v_1;
    float r2_1 = u_1 * u_1 + v_1 * v_1;
    float s_diff_r2_0 = _S202 + _S202 + (_S203 + _S203);
    float _S204 = (*coeffs_3)[int(0)] + r2_1 * (*coeffs_3)[int(1)];
    float radial_0 = 1.0f + r2_1 * _S204;
    float _S205 = 2.0f * (*coeffs_3)[int(2)];
    float _S206 = _S205 * u_1;
    float _S207 = 2.0f * u_1;
    float _S208 = 2.0f * (*coeffs_3)[int(3)];
    float _S209 = _S208 * u_1;
    float _S210 = 2.0f * v_1;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S211 = { dpuv_1->primal_0 * make_float2 (radial_0) + make_float2 (_S206 * v_1 + (*coeffs_3)[int(3)] * (r2_1 + _S207 * u_1), _S209 * v_1 + (*coeffs_3)[int(2)] * (r2_1 + _S210 * v_1)), dpuv_1->differential_0 * make_float2 (radial_0) + make_float2 (s_diff_r2_0 * _S204 + s_diff_r2_0 * (*coeffs_3)[int(1)] * r2_1) * dpuv_1->primal_0 + make_float2 (s_diff_u_0 * _S205 * v_1 + s_diff_v_0 * _S206 + (s_diff_r2_0 + (s_diff_u_0 * 2.0f * u_1 + s_diff_u_0 * _S207)) * (*coeffs_3)[int(3)], s_diff_u_0 * _S208 * v_1 + s_diff_v_0 * _S209 + (s_diff_r2_0 + (s_diff_v_0 * 2.0f * v_1 + s_diff_v_0 * _S210)) * (*coeffs_3)[int(2)]) };
    return _S211;
}

inline __device__ bool undistort_point_1(float2  uv_10, FixedArray<float, 4>  * dist_coeffs_9, int maxiter_1, float2  * uv_undist_1)
{
    int i_5 = int(0);
    float2  q_0 = uv_10;
    for(;;)
    {
        if(i_5 < maxiter_1)
        {
        }
        else
        {
            break;
        }
        float2  _S212 = DistOpenCV_distort_0(q_0, dist_coeffs_9);
        float2  r_7 = _S212 - uv_10;
        float2  _S213 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S214;
        (&_S214)->primal_0 = q_0;
        (&_S214)->differential_0 = _S213;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S215 = s_fwd_DistOpenCV_distort_0(&_S214, dist_coeffs_9);
        float2  _S216 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S217;
        (&_S217)->primal_0 = q_0;
        (&_S217)->differential_0 = _S216;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S218 = s_fwd_DistOpenCV_distort_0(&_S217, dist_coeffs_9);
        Matrix<float, 2, 2>  _S219 = transpose_1(makeMatrix<float, 2, 2> (_S215.differential_0, _S218.differential_0));
        float inv_det_0 = 1.0f / (_S219.rows[int(0)].x * _S219.rows[int(1)].y - _S219.rows[int(0)].y * _S219.rows[int(1)].x);
        float _S220 = r_7.x;
        float _S221 = r_7.y;
        float2  q_1 = q_0 - make_float2 ((_S220 * _S219.rows[int(1)].y - _S221 * _S219.rows[int(0)].y) * inv_det_0, (- _S220 * _S219.rows[int(1)].x + _S221 * _S219.rows[int(0)].x) * inv_det_0);
        i_5 = i_5 + int(1);
        q_0 = q_1;
    }
    *uv_undist_1 = q_0;
    float2  _S222 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S223;
    (&_S223)->primal_0 = q_0;
    (&_S223)->differential_0 = _S222;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S224 = s_fwd_DistOpenCV_distort_0(&_S223, dist_coeffs_9);
    float2  _S225 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S226;
    (&_S226)->primal_0 = q_0;
    (&_S226)->differential_0 = _S225;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S227 = s_fwd_DistOpenCV_distort_0(&_S226, dist_coeffs_9);
    Matrix<float, 2, 2>  _S228 = transpose_1(makeMatrix<float, 2, 2> (_S224.differential_0, _S227.differential_0));
    float _S229 = (F32_min((determinant_0(_S228)), ((F32_min((_S228.rows[int(0)].x), (_S228.rows[int(1)].y))))));
    bool _S230;
    if(_S229 > 0.25f)
    {
        _S230 = _S229 < 4.0f;
    }
    else
    {
        _S230 = false;
    }
    if(_S230)
    {
        float2  _S231 = DistOpenCV_distort_0(q_0, dist_coeffs_9);
        _S230 = (dot_0(q_0, _S231)) >= 0.0f;
    }
    else
    {
        _S230 = false;
    }
    if(_S230)
    {
        float2  _S232 = DistOpenCV_distort_0(*uv_undist_1, dist_coeffs_9);
        _S230 = (length_0(_S232 - uv_10)) < 0.00999999977648258f;
    }
    else
    {
        _S230 = false;
    }
    return _S230;
}

inline __device__ float2  DistThinPrism_distort_0(float2  uv_11, FixedArray<float, 8>  * coeffs_4)
{
    float u_2 = uv_11.x;
    float v_2 = uv_11.y;
    float r2_2 = u_2 * u_2 + v_2 * v_2;
    return uv_11 * make_float2 (1.0f + r2_2 * ((*coeffs_4)[int(0)] + r2_2 * ((*coeffs_4)[int(1)] + r2_2 * ((*coeffs_4)[int(2)] + r2_2 * (*coeffs_4)[int(3)])))) + make_float2 (2.0f * (*coeffs_4)[int(4)] * u_2 * v_2 + (*coeffs_4)[int(5)] * (r2_2 + 2.0f * u_2 * u_2) + (*coeffs_4)[int(6)] * r2_2, 2.0f * (*coeffs_4)[int(5)] * u_2 * v_2 + (*coeffs_4)[int(4)] * (r2_2 + 2.0f * v_2 * v_2) + (*coeffs_4)[int(7)] * r2_2);
}

inline __device__ DiffPair_vectorx3Cfloatx2C2x3E_0 s_fwd_DistThinPrism_distort_0(DiffPair_vectorx3Cfloatx2C2x3E_0 * dpuv_2, FixedArray<float, 8>  * coeffs_5)
{
    float u_3 = dpuv_2->primal_0.x;
    float s_diff_u_1 = dpuv_2->differential_0.x;
    float v_3 = dpuv_2->primal_0.y;
    float s_diff_v_1 = dpuv_2->differential_0.y;
    float _S233 = s_diff_u_1 * u_3;
    float _S234 = s_diff_v_1 * v_3;
    float r2_3 = u_3 * u_3 + v_3 * v_3;
    float s_diff_r2_1 = _S233 + _S233 + (_S234 + _S234);
    float _S235 = (*coeffs_5)[int(2)] + r2_3 * (*coeffs_5)[int(3)];
    float _S236 = (*coeffs_5)[int(1)] + r2_3 * _S235;
    float _S237 = (*coeffs_5)[int(0)] + r2_3 * _S236;
    float radial_1 = 1.0f + r2_3 * _S237;
    float _S238 = 2.0f * (*coeffs_5)[int(4)];
    float _S239 = _S238 * u_3;
    float _S240 = 2.0f * u_3;
    float _S241 = 2.0f * (*coeffs_5)[int(5)];
    float _S242 = _S241 * u_3;
    float _S243 = 2.0f * v_3;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S244 = { dpuv_2->primal_0 * make_float2 (radial_1) + make_float2 (_S239 * v_3 + (*coeffs_5)[int(5)] * (r2_3 + _S240 * u_3) + (*coeffs_5)[int(6)] * r2_3, _S242 * v_3 + (*coeffs_5)[int(4)] * (r2_3 + _S243 * v_3) + (*coeffs_5)[int(7)] * r2_3), dpuv_2->differential_0 * make_float2 (radial_1) + make_float2 (s_diff_r2_1 * _S237 + (s_diff_r2_1 * _S236 + (s_diff_r2_1 * _S235 + s_diff_r2_1 * (*coeffs_5)[int(3)] * r2_3) * r2_3) * r2_3) * dpuv_2->primal_0 + make_float2 (s_diff_u_1 * _S238 * v_3 + s_diff_v_1 * _S239 + (s_diff_r2_1 + (s_diff_u_1 * 2.0f * u_3 + s_diff_u_1 * _S240)) * (*coeffs_5)[int(5)] + s_diff_r2_1 * (*coeffs_5)[int(6)], s_diff_u_1 * _S241 * v_3 + s_diff_v_1 * _S242 + (s_diff_r2_1 + (s_diff_v_1 * 2.0f * v_3 + s_diff_v_1 * _S243)) * (*coeffs_5)[int(4)] + s_diff_r2_1 * (*coeffs_5)[int(7)]) };
    return _S244;
}

inline __device__ bool undistort_point_2(float2  uv_12, FixedArray<float, 8>  * dist_coeffs_10, int maxiter_2, float2  * uv_undist_2)
{
    int i_6 = int(0);
    float2  q_2 = uv_12;
    for(;;)
    {
        if(i_6 < maxiter_2)
        {
        }
        else
        {
            break;
        }
        float2  _S245 = DistThinPrism_distort_0(q_2, dist_coeffs_10);
        float2  r_8 = _S245 - uv_12;
        float2  _S246 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S247;
        (&_S247)->primal_0 = q_2;
        (&_S247)->differential_0 = _S246;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S248 = s_fwd_DistThinPrism_distort_0(&_S247, dist_coeffs_10);
        float2  _S249 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S250;
        (&_S250)->primal_0 = q_2;
        (&_S250)->differential_0 = _S249;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S251 = s_fwd_DistThinPrism_distort_0(&_S250, dist_coeffs_10);
        Matrix<float, 2, 2>  _S252 = transpose_1(makeMatrix<float, 2, 2> (_S248.differential_0, _S251.differential_0));
        float inv_det_1 = 1.0f / (_S252.rows[int(0)].x * _S252.rows[int(1)].y - _S252.rows[int(0)].y * _S252.rows[int(1)].x);
        float _S253 = r_8.x;
        float _S254 = r_8.y;
        float2  q_3 = q_2 - make_float2 ((_S253 * _S252.rows[int(1)].y - _S254 * _S252.rows[int(0)].y) * inv_det_1, (- _S253 * _S252.rows[int(1)].x + _S254 * _S252.rows[int(0)].x) * inv_det_1);
        i_6 = i_6 + int(1);
        q_2 = q_3;
    }
    *uv_undist_2 = q_2;
    float2  _S255 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S256;
    (&_S256)->primal_0 = q_2;
    (&_S256)->differential_0 = _S255;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S257 = s_fwd_DistThinPrism_distort_0(&_S256, dist_coeffs_10);
    float2  _S258 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S259;
    (&_S259)->primal_0 = q_2;
    (&_S259)->differential_0 = _S258;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S260 = s_fwd_DistThinPrism_distort_0(&_S259, dist_coeffs_10);
    Matrix<float, 2, 2>  _S261 = transpose_1(makeMatrix<float, 2, 2> (_S257.differential_0, _S260.differential_0));
    float _S262 = (F32_min((determinant_0(_S261)), ((F32_min((_S261.rows[int(0)].x), (_S261.rows[int(1)].y))))));
    bool _S263;
    if(_S262 > 0.25f)
    {
        _S263 = _S262 < 4.0f;
    }
    else
    {
        _S263 = false;
    }
    if(_S263)
    {
        float2  _S264 = DistThinPrism_distort_0(q_2, dist_coeffs_10);
        _S263 = (dot_0(q_2, _S264)) >= 0.0f;
    }
    else
    {
        _S263 = false;
    }
    if(_S263)
    {
        float2  _S265 = DistThinPrism_distort_0(*uv_undist_2, dist_coeffs_10);
        _S263 = (length_0(_S265 - uv_12)) < 0.00999999977648258f;
    }
    else
    {
        _S263 = false;
    }
    return _S263;
}

inline __device__ bool undistort_point_none(float2  uv_13, int camera_model_1, FixedArray<float, 1>  dist_coeffs_11, float2  * uv_undist_3)
{
    bool _S266;
    for(;;)
    {
        *uv_undist_3 = make_float2 (0.0f);
        if(camera_model_1 == int(3))
        {
            float lon_0 = uv_13.x;
            float lat_0 = uv_13.y;
            float cl_0 = (F32_cos((lat_0)));
            *uv_undist_3 = make_float2 (cl_0 * (F32_sin((lon_0))), (F32_sin((lat_0)))) / make_float2 ((F32_max((cl_0 * (F32_cos((lon_0)))), (9.999999960041972e-13f))));
            _S266 = true;
            break;
        }
        FixedArray<float, 1>  _S267 = dist_coeffs_11;
        float2  uv_u_0;
        bool _S268 = undistort_point_0(uv_13, &_S267, int(8), &uv_u_0);
        if(!_S268)
        {
            _S266 = false;
            break;
        }
        float2  _S269 = uv_u_0;
        float3  raydir_0;
        if(camera_model_1 == int(1))
        {
            float r_9 = length_0(_S269);
            float s_0;
            if(r_9 < 0.00100000004749745f)
            {
                s_0 = 1.0f - r_9 * r_9 / 6.0f;
            }
            else
            {
                s_0 = (F32_sin((r_9))) / r_9;
            }
            raydir_0 = make_float3 ((_S269 * make_float2 (s_0)).x, (_S269 * make_float2 (s_0)).y, (F32_cos((r_9))));
        }
        else
        {
            if(camera_model_1 == int(2))
            {
                float r_10 = length_0(_S269);
                raydir_0 = make_float3 ((_S269 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_10 * r_10)))))))).x, (_S269 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_10 * r_10)))))))).y, 1.0f - 0.5f * r_10 * r_10);
            }
            else
            {
                raydir_0 = make_float3 (_S269.x, _S269.y, 1.0f);
            }
        }
        *uv_undist_3 = float2 {raydir_0.x, raydir_0.y} / make_float2 ((F32_max((raydir_0.z), (9.999999960041972e-13f))));
        _S266 = true;
        break;
    }
    return _S266;
}

inline __device__ bool unproject_point_none(float2  uv_14, int camera_model_2, FixedArray<float, 1>  dist_coeffs_12, float3  * raydir_1)
{
    bool _S270;
    for(;;)
    {
        if(camera_model_2 == int(4))
        {
            *raydir_1 = make_float3 (0.0f, 0.0f, 1.0f);
            _S270 = true;
            break;
        }
        int3  _S271 = make_int3 (int(0));
        float3  _S272 = make_float3 ((float)_S271.x, (float)_S271.y, (float)_S271.z);
        *raydir_1 = _S272;
        if(camera_model_2 == int(3))
        {
            float lon_1 = uv_14.x;
            float lat_1 = uv_14.y;
            float cl_1 = (F32_cos((lat_1)));
            *raydir_1 = make_float3 (cl_1 * (F32_sin((lon_1))), (F32_sin((lat_1))), cl_1 * (F32_cos((lon_1))));
            _S270 = true;
            break;
        }
        FixedArray<float, 1>  _S273 = dist_coeffs_12;
        float2  uv_u_1;
        bool _S274 = undistort_point_0(uv_14, &_S273, int(8), &uv_u_1);
        if(!_S274)
        {
            _S270 = false;
            break;
        }
        float2  _S275 = uv_u_1;
        if(camera_model_2 == int(1))
        {
            float r_11 = length_0(_S275);
            float s_1;
            if(r_11 < 0.00100000004749745f)
            {
                s_1 = 1.0f - r_11 * r_11 / 6.0f;
            }
            else
            {
                s_1 = (F32_sin((r_11))) / r_11;
            }
            *raydir_1 = make_float3 ((_S275 * make_float2 (s_1)).x, (_S275 * make_float2 (s_1)).y, (F32_cos((r_11))));
        }
        else
        {
            if(camera_model_2 == int(2))
            {
                float r_12 = length_0(_S275);
                *raydir_1 = make_float3 ((_S275 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_12 * r_12)))))))).x, (_S275 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_12 * r_12)))))))).y, 1.0f - 0.5f * r_12 * r_12);
            }
            else
            {
                *raydir_1 = make_float3 (_S275.x, _S275.y, 1.0f);
            }
        }
        _S270 = true;
        break;
    }
    return _S270;
}

inline __device__ float3  normalize_0(float3  x_13)
{
    return x_13 / make_float3 (length_1(x_13));
}

inline __device__ float4  normalize_1(float4  x_14)
{
    return x_14 / make_float4 (length_2(x_14));
}

inline __device__ bool generate_ray_none(float2  uv_15, int camera_model_3, FixedArray<float, 1>  dist_coeffs_13, float3  * raydir_2)
{
    bool _S276;
    for(;;)
    {
        if(camera_model_3 == int(4))
        {
            *raydir_2 = make_float3 (0.0f, 0.0f, 1.0f);
            _S276 = true;
            break;
        }
        if(camera_model_3 == int(3))
        {
            float _S277 = uv_15.x;
            if((F32_abs((_S277))) > 3.14159274101257324f)
            {
                _S276 = true;
            }
            else
            {
                _S276 = (F32_abs((uv_15.y))) > 1.57079637050628662f;
            }
            if(_S276)
            {
                int3  _S278 = make_int3 (int(0));
                float3  _S279 = make_float3 ((float)_S278.x, (float)_S278.y, (float)_S278.z);
                *raydir_2 = _S279;
                _S276 = false;
                break;
            }
            float lat_2 = uv_15.y;
            float cl_2 = (F32_cos((lat_2)));
            *raydir_2 = make_float3 (cl_2 * (F32_sin((_S277))), (F32_sin((lat_2))), cl_2 * (F32_cos((_S277))));
            _S276 = true;
            break;
        }
        FixedArray<float, 1>  _S280 = dist_coeffs_13;
        float2  uv_u_2;
        bool _S281 = undistort_point_0(uv_15, &_S280, int(8), &uv_u_2);
        if(!_S281)
        {
            int3  _S282 = make_int3 (int(0));
            float3  _S283 = make_float3 ((float)_S282.x, (float)_S282.y, (float)_S282.z);
            *raydir_2 = _S283;
            _S276 = false;
            break;
        }
        float2  _S284 = uv_u_2;
        if(camera_model_3 == int(1))
        {
            float r_13 = length_0(_S284);
            if(r_13 >= 3.14159274101257324f)
            {
                int3  _S285 = make_int3 (int(0));
                float3  _S286 = make_float3 ((float)_S285.x, (float)_S285.y, (float)_S285.z);
                *raydir_2 = _S286;
                _S276 = false;
                break;
            }
            float s_2;
            if(r_13 < 0.00100000004749745f)
            {
                s_2 = 1.0f - r_13 * r_13 / 6.0f;
            }
            else
            {
                s_2 = (F32_sin((r_13))) / r_13;
            }
            *raydir_2 = make_float3 ((_S284 * make_float2 (s_2)).x, (_S284 * make_float2 (s_2)).y, (F32_cos((r_13))));
        }
        else
        {
            if(camera_model_3 == int(2))
            {
                float r_14 = length_0(_S284);
                if(r_14 >= 2.0f)
                {
                    int3  _S287 = make_int3 (int(0));
                    float3  _S288 = make_float3 ((float)_S287.x, (float)_S287.y, (float)_S287.z);
                    *raydir_2 = _S288;
                    _S276 = false;
                    break;
                }
                *raydir_2 = make_float3 ((_S284 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_14 * r_14)))))))).x, (_S284 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_14 * r_14)))))))).y, 1.0f - 0.5f * r_14 * r_14);
            }
            else
            {
                *raydir_2 = make_float3 (_S284.x, _S284.y, 1.0f);
            }
        }
        *raydir_2 = normalize_0(*raydir_2);
        _S276 = true;
        break;
    }
    return _S276;
}

inline __device__ void _d_cross_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * a_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * b_0, float3  dOut_7)
{
    float _S289 = dOut_7.y;
    float _S290 = dOut_7.z;
    float _S291 = dOut_7.x;
    float _S292 = (*a_0).primal_0.z * _S289 + - (*a_0).primal_0.y * _S290;
    float _S293 = - (*a_0).primal_0.z * _S291 + (*a_0).primal_0.x * _S290;
    float _S294 = (*a_0).primal_0.y * _S291 + - (*a_0).primal_0.x * _S289;
    float3  _S295 = make_float3 (- (*b_0).primal_0.z * _S289 + (*b_0).primal_0.y * _S290, (*b_0).primal_0.z * _S291 + - (*b_0).primal_0.x * _S290, - (*b_0).primal_0.y * _S291 + (*b_0).primal_0.x * _S289);
    a_0->primal_0 = (*a_0).primal_0;
    a_0->differential_0 = _S295;
    float3  _S296 = make_float3 (_S292, _S293, _S294);
    b_0->primal_0 = (*b_0).primal_0;
    b_0->differential_0 = _S296;
    return;
}

inline __device__ float3  cross_0(float3  left_4, float3  right_4)
{
    float _S297 = left_4.y;
    float _S298 = right_4.z;
    float _S299 = left_4.z;
    float _S300 = right_4.y;
    float _S301 = right_4.x;
    float _S302 = left_4.x;
    return make_float3 (_S297 * _S298 - _S299 * _S300, _S299 * _S301 - _S302 * _S298, _S302 * _S300 - _S297 * _S301);
}

inline __device__ void _d_rsqrt_0(DiffPair_float_0 * dpx_9, float dOut_8)
{
    float _S303 = -0.5f / ((*dpx_9).primal_0 * (F32_sqrt(((*dpx_9).primal_0)))) * dOut_8;
    dpx_9->primal_0 = (*dpx_9).primal_0;
    dpx_9->differential_0 = _S303;
    return;
}

inline __device__ bool pixel_rect_quad_0(int camera_model_4, float4  intrins_8, FixedArray<float, 1>  * dist_coeffs_14, float2  lo_0, float2  hi_0, float3  * q0_0, float3  * q1_0, float3  * q2_0, float3  * q3_0)
{
    bool ok_0;
    float s_3;
    float2  _S304;
    float2  _S305;
    float3  * _S306;
    bool _S307;
    float3  _S308 = make_float3 (0.0f);
    *q0_0 = _S308;
    *q1_0 = _S308;
    *q2_0 = *q0_0;
    *q3_0 = *q0_0;
    float2  _S309 = make_float2 (hi_0.x, lo_0.y);
    float2  _S310 = make_float2 (lo_0.x, hi_0.y);
    FixedArray<float3 , 4>  r_15;
    FixedArray<float3 , 4>  n_0;
    for(;;)
    {
        float2  _S311 = float2 {intrins_8.z, intrins_8.w};
        _S304 = _S311;
        float2  _S312 = lo_0 - _S311;
        float2  _S313 = float2 {intrins_8.x, intrins_8.y};
        _S305 = _S313;
        float2  _S314 = _S312 / _S313;
        _S306 = &r_15[int(0)];
        for(;;)
        {
            bool _S315 = camera_model_4 == int(4);
            _S307 = _S315;
            if(_S315)
            {
                r_15[int(0)] = make_float3 (0.0f, 0.0f, 1.0f);
                ok_0 = true;
                break;
            }
            if(camera_model_4 == int(3))
            {
                float _S316 = _S314.x;
                if((F32_abs((_S316))) > 3.14159274101257324f)
                {
                    ok_0 = true;
                }
                else
                {
                    ok_0 = (F32_abs((_S314.y))) > 1.57079637050628662f;
                }
                if(ok_0)
                {
                    int3  _S317 = make_int3 (int(0));
                    float3  _S318 = make_float3 ((float)_S317.x, (float)_S317.y, (float)_S317.z);
                    r_15[int(0)] = _S318;
                    ok_0 = false;
                    break;
                }
                float lat_3 = _S314.y;
                float cl_3 = (F32_cos((lat_3)));
                r_15[int(0)] = make_float3 (cl_3 * (F32_sin((_S316))), (F32_sin((lat_3))), cl_3 * (F32_cos((_S316))));
                ok_0 = true;
                break;
            }
            float2  uv_u_3;
            bool _S319 = undistort_point_0(_S314, dist_coeffs_14, int(8), &uv_u_3);
            if(!_S319)
            {
                int3  _S320 = make_int3 (int(0));
                float3  _S321 = make_float3 ((float)_S320.x, (float)_S320.y, (float)_S320.z);
                r_15[int(0)] = _S321;
                ok_0 = false;
                break;
            }
            float2  _S322 = uv_u_3;
            if(camera_model_4 == int(1))
            {
                float r_16 = length_0(_S322);
                if(r_16 >= 3.14159274101257324f)
                {
                    int3  _S323 = make_int3 (int(0));
                    float3  _S324 = make_float3 ((float)_S323.x, (float)_S323.y, (float)_S323.z);
                    r_15[int(0)] = _S324;
                    ok_0 = false;
                    break;
                }
                if(r_16 < 0.00100000004749745f)
                {
                    s_3 = 1.0f - r_16 * r_16 / 6.0f;
                }
                else
                {
                    s_3 = (F32_sin((r_16))) / r_16;
                }
                r_15[int(0)] = make_float3 ((_S322 * make_float2 (s_3)).x, (_S322 * make_float2 (s_3)).y, (F32_cos((r_16))));
            }
            else
            {
                if(camera_model_4 == int(2))
                {
                    float r_17 = length_0(_S322);
                    if(r_17 >= 2.0f)
                    {
                        int3  _S325 = make_int3 (int(0));
                        float3  _S326 = make_float3 ((float)_S325.x, (float)_S325.y, (float)_S325.z);
                        r_15[int(0)] = _S326;
                        ok_0 = false;
                        break;
                    }
                    r_15[int(0)] = make_float3 ((_S322 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_17 * r_17)))))))).x, (_S322 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_17 * r_17)))))))).y, 1.0f - 0.5f * r_17 * r_17);
                }
                else
                {
                    r_15[int(0)] = make_float3 (_S322.x, _S322.y, 1.0f);
                }
            }
            r_15[int(0)] = normalize_0(r_15[int(0)]);
            ok_0 = true;
            break;
        }
        if(ok_0)
        {
            float2  _S327 = (_S309 - _S311) / _S313;
            for(;;)
            {
                if(_S307)
                {
                    r_15[int(1)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_0 = true;
                    break;
                }
                if(camera_model_4 == int(3))
                {
                    float _S328 = _S327.x;
                    if((F32_abs((_S328))) > 3.14159274101257324f)
                    {
                        ok_0 = true;
                    }
                    else
                    {
                        ok_0 = (F32_abs((_S327.y))) > 1.57079637050628662f;
                    }
                    if(ok_0)
                    {
                        int3  _S329 = make_int3 (int(0));
                        float3  _S330 = make_float3 ((float)_S329.x, (float)_S329.y, (float)_S329.z);
                        r_15[int(1)] = _S330;
                        ok_0 = false;
                        break;
                    }
                    float lat_4 = _S327.y;
                    float cl_4 = (F32_cos((lat_4)));
                    r_15[int(1)] = make_float3 (cl_4 * (F32_sin((_S328))), (F32_sin((lat_4))), cl_4 * (F32_cos((_S328))));
                    ok_0 = true;
                    break;
                }
                float2  uv_u_4;
                bool _S331 = undistort_point_0(_S327, dist_coeffs_14, int(8), &uv_u_4);
                if(!_S331)
                {
                    int3  _S332 = make_int3 (int(0));
                    float3  _S333 = make_float3 ((float)_S332.x, (float)_S332.y, (float)_S332.z);
                    r_15[int(1)] = _S333;
                    ok_0 = false;
                    break;
                }
                float2  _S334 = uv_u_4;
                if(camera_model_4 == int(1))
                {
                    float r_18 = length_0(_S334);
                    if(r_18 >= 3.14159274101257324f)
                    {
                        int3  _S335 = make_int3 (int(0));
                        float3  _S336 = make_float3 ((float)_S335.x, (float)_S335.y, (float)_S335.z);
                        r_15[int(1)] = _S336;
                        ok_0 = false;
                        break;
                    }
                    if(r_18 < 0.00100000004749745f)
                    {
                        s_3 = 1.0f - r_18 * r_18 / 6.0f;
                    }
                    else
                    {
                        s_3 = (F32_sin((r_18))) / r_18;
                    }
                    r_15[int(1)] = make_float3 ((_S334 * make_float2 (s_3)).x, (_S334 * make_float2 (s_3)).y, (F32_cos((r_18))));
                }
                else
                {
                    if(camera_model_4 == int(2))
                    {
                        float r_19 = length_0(_S334);
                        if(r_19 >= 2.0f)
                        {
                            int3  _S337 = make_int3 (int(0));
                            float3  _S338 = make_float3 ((float)_S337.x, (float)_S337.y, (float)_S337.z);
                            r_15[int(1)] = _S338;
                            ok_0 = false;
                            break;
                        }
                        r_15[int(1)] = make_float3 ((_S334 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_19 * r_19)))))))).x, (_S334 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_19 * r_19)))))))).y, 1.0f - 0.5f * r_19 * r_19);
                    }
                    else
                    {
                        r_15[int(1)] = make_float3 (_S334.x, _S334.y, 1.0f);
                    }
                }
                r_15[int(1)] = normalize_0(r_15[int(1)]);
                ok_0 = true;
                break;
            }
        }
        else
        {
            ok_0 = false;
        }
        if(ok_0)
        {
            float2  _S339 = (hi_0 - _S311) / _S313;
            for(;;)
            {
                if(_S307)
                {
                    r_15[int(2)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_0 = true;
                    break;
                }
                if(camera_model_4 == int(3))
                {
                    float _S340 = _S339.x;
                    if((F32_abs((_S340))) > 3.14159274101257324f)
                    {
                        ok_0 = true;
                    }
                    else
                    {
                        ok_0 = (F32_abs((_S339.y))) > 1.57079637050628662f;
                    }
                    if(ok_0)
                    {
                        int3  _S341 = make_int3 (int(0));
                        float3  _S342 = make_float3 ((float)_S341.x, (float)_S341.y, (float)_S341.z);
                        r_15[int(2)] = _S342;
                        ok_0 = false;
                        break;
                    }
                    float lat_5 = _S339.y;
                    float cl_5 = (F32_cos((lat_5)));
                    r_15[int(2)] = make_float3 (cl_5 * (F32_sin((_S340))), (F32_sin((lat_5))), cl_5 * (F32_cos((_S340))));
                    ok_0 = true;
                    break;
                }
                float2  uv_u_5;
                bool _S343 = undistort_point_0(_S339, dist_coeffs_14, int(8), &uv_u_5);
                if(!_S343)
                {
                    int3  _S344 = make_int3 (int(0));
                    float3  _S345 = make_float3 ((float)_S344.x, (float)_S344.y, (float)_S344.z);
                    r_15[int(2)] = _S345;
                    ok_0 = false;
                    break;
                }
                float2  _S346 = uv_u_5;
                if(camera_model_4 == int(1))
                {
                    float r_20 = length_0(_S346);
                    if(r_20 >= 3.14159274101257324f)
                    {
                        int3  _S347 = make_int3 (int(0));
                        float3  _S348 = make_float3 ((float)_S347.x, (float)_S347.y, (float)_S347.z);
                        r_15[int(2)] = _S348;
                        ok_0 = false;
                        break;
                    }
                    if(r_20 < 0.00100000004749745f)
                    {
                        s_3 = 1.0f - r_20 * r_20 / 6.0f;
                    }
                    else
                    {
                        s_3 = (F32_sin((r_20))) / r_20;
                    }
                    r_15[int(2)] = make_float3 ((_S346 * make_float2 (s_3)).x, (_S346 * make_float2 (s_3)).y, (F32_cos((r_20))));
                }
                else
                {
                    if(camera_model_4 == int(2))
                    {
                        float r_21 = length_0(_S346);
                        if(r_21 >= 2.0f)
                        {
                            int3  _S349 = make_int3 (int(0));
                            float3  _S350 = make_float3 ((float)_S349.x, (float)_S349.y, (float)_S349.z);
                            r_15[int(2)] = _S350;
                            ok_0 = false;
                            break;
                        }
                        r_15[int(2)] = make_float3 ((_S346 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_21 * r_21)))))))).x, (_S346 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_21 * r_21)))))))).y, 1.0f - 0.5f * r_21 * r_21);
                    }
                    else
                    {
                        r_15[int(2)] = make_float3 (_S346.x, _S346.y, 1.0f);
                    }
                }
                r_15[int(2)] = normalize_0(r_15[int(2)]);
                ok_0 = true;
                break;
            }
        }
        else
        {
            ok_0 = false;
        }
        if(ok_0)
        {
            float2  _S351 = (_S310 - _S311) / _S313;
            for(;;)
            {
                if(_S307)
                {
                    r_15[int(3)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_0 = true;
                    break;
                }
                if(camera_model_4 == int(3))
                {
                    float _S352 = _S351.x;
                    if((F32_abs((_S352))) > 3.14159274101257324f)
                    {
                        ok_0 = true;
                    }
                    else
                    {
                        ok_0 = (F32_abs((_S351.y))) > 1.57079637050628662f;
                    }
                    if(ok_0)
                    {
                        int3  _S353 = make_int3 (int(0));
                        float3  _S354 = make_float3 ((float)_S353.x, (float)_S353.y, (float)_S353.z);
                        r_15[int(3)] = _S354;
                        ok_0 = false;
                        break;
                    }
                    float lat_6 = _S351.y;
                    float cl_6 = (F32_cos((lat_6)));
                    r_15[int(3)] = make_float3 (cl_6 * (F32_sin((_S352))), (F32_sin((lat_6))), cl_6 * (F32_cos((_S352))));
                    ok_0 = true;
                    break;
                }
                float2  uv_u_6;
                bool _S355 = undistort_point_0(_S351, dist_coeffs_14, int(8), &uv_u_6);
                if(!_S355)
                {
                    int3  _S356 = make_int3 (int(0));
                    float3  _S357 = make_float3 ((float)_S356.x, (float)_S356.y, (float)_S356.z);
                    r_15[int(3)] = _S357;
                    ok_0 = false;
                    break;
                }
                float2  _S358 = uv_u_6;
                if(camera_model_4 == int(1))
                {
                    float r_22 = length_0(_S358);
                    if(r_22 >= 3.14159274101257324f)
                    {
                        int3  _S359 = make_int3 (int(0));
                        float3  _S360 = make_float3 ((float)_S359.x, (float)_S359.y, (float)_S359.z);
                        r_15[int(3)] = _S360;
                        ok_0 = false;
                        break;
                    }
                    if(r_22 < 0.00100000004749745f)
                    {
                        s_3 = 1.0f - r_22 * r_22 / 6.0f;
                    }
                    else
                    {
                        s_3 = (F32_sin((r_22))) / r_22;
                    }
                    r_15[int(3)] = make_float3 ((_S358 * make_float2 (s_3)).x, (_S358 * make_float2 (s_3)).y, (F32_cos((r_22))));
                }
                else
                {
                    if(camera_model_4 == int(2))
                    {
                        float r_23 = length_0(_S358);
                        if(r_23 >= 2.0f)
                        {
                            int3  _S361 = make_int3 (int(0));
                            float3  _S362 = make_float3 ((float)_S361.x, (float)_S361.y, (float)_S361.z);
                            r_15[int(3)] = _S362;
                            ok_0 = false;
                            break;
                        }
                        r_15[int(3)] = make_float3 ((_S358 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_23 * r_23)))))))).x, (_S358 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_23 * r_23)))))))).y, 1.0f - 0.5f * r_23 * r_23);
                    }
                    else
                    {
                        r_15[int(3)] = make_float3 (_S358.x, _S358.y, 1.0f);
                    }
                }
                r_15[int(3)] = normalize_0(r_15[int(3)]);
                ok_0 = true;
                break;
            }
        }
        else
        {
            ok_0 = false;
        }
        break;
    }
    if(ok_0)
    {
        ok_0 = (dot_1(*_S306, r_15[int(2)])) > 0.5f;
    }
    else
    {
        ok_0 = false;
    }
    if(ok_0)
    {
        ok_0 = (dot_1(r_15[int(1)], r_15[int(3)])) > 0.5f;
    }
    else
    {
        ok_0 = false;
    }
    float3  mid_0;
    if(ok_0)
    {
        float2  _S363 = (make_float2 (0.5f) * (lo_0 + _S309) - _S304) / _S305;
        for(;;)
        {
            if(_S307)
            {
                float3  _S364 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_0 = true;
                mid_0 = _S364;
                break;
            }
            if(camera_model_4 == int(3))
            {
                float _S365 = _S363.x;
                if((F32_abs((_S365))) > 3.14159274101257324f)
                {
                    ok_0 = true;
                }
                else
                {
                    ok_0 = (F32_abs((_S363.y))) > 1.57079637050628662f;
                }
                if(ok_0)
                {
                    int3  _S366 = make_int3 (int(0));
                    float3  _S367 = make_float3 ((float)_S366.x, (float)_S366.y, (float)_S366.z);
                    ok_0 = false;
                    mid_0 = _S367;
                    break;
                }
                float lat_7 = _S363.y;
                float cl_7 = (F32_cos((lat_7)));
                float3  _S368 = make_float3 (cl_7 * (F32_sin((_S365))), (F32_sin((lat_7))), cl_7 * (F32_cos((_S365))));
                ok_0 = true;
                mid_0 = _S368;
                break;
            }
            float2  uv_u_7;
            bool _S369 = undistort_point_0(_S363, dist_coeffs_14, int(8), &uv_u_7);
            if(!_S369)
            {
                int3  _S370 = make_int3 (int(0));
                float3  _S371 = make_float3 ((float)_S370.x, (float)_S370.y, (float)_S370.z);
                ok_0 = false;
                mid_0 = _S371;
                break;
            }
            float2  _S372 = uv_u_7;
            if(camera_model_4 == int(1))
            {
                float r_24 = length_0(_S372);
                if(r_24 >= 3.14159274101257324f)
                {
                    int3  _S373 = make_int3 (int(0));
                    float3  _S374 = make_float3 ((float)_S373.x, (float)_S373.y, (float)_S373.z);
                    ok_0 = false;
                    mid_0 = _S374;
                    break;
                }
                if(r_24 < 0.00100000004749745f)
                {
                    s_3 = 1.0f - r_24 * r_24 / 6.0f;
                }
                else
                {
                    s_3 = (F32_sin((r_24))) / r_24;
                }
                mid_0 = make_float3 ((_S372 * make_float2 (s_3)).x, (_S372 * make_float2 (s_3)).y, (F32_cos((r_24))));
            }
            else
            {
                if(camera_model_4 == int(2))
                {
                    float r_25 = length_0(_S372);
                    if(r_25 >= 2.0f)
                    {
                        int3  _S375 = make_int3 (int(0));
                        float3  _S376 = make_float3 ((float)_S375.x, (float)_S375.y, (float)_S375.z);
                        ok_0 = false;
                        mid_0 = _S376;
                        break;
                    }
                    mid_0 = make_float3 ((_S372 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_25 * r_25)))))))).x, (_S372 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_25 * r_25)))))))).y, 1.0f - 0.5f * r_25 * r_25);
                }
                else
                {
                    mid_0 = make_float3 (_S372.x, _S372.y, 1.0f);
                }
            }
            float3  _S377 = normalize_0(mid_0);
            ok_0 = true;
            mid_0 = _S377;
            break;
        }
    }
    else
    {
        ok_0 = false;
    }
    float3  along_0 = r_15[int(1)] - *_S306;
    float3  _S378 = cross_0(*_S306, along_0);
    n_0[int(0)] = _S378;
    float3  chord_0 = normalize_0(*_S306 + r_15[int(1)]);
    if((dot_1(_S378, mid_0)) < 0.0f)
    {
        n_0[int(0)] = cross_0(mid_0 + (mid_0 - chord_0), along_0);
    }
    if(ok_0)
    {
        float2  _S379 = (make_float2 (0.5f) * (_S309 + hi_0) - _S304) / _S305;
        for(;;)
        {
            if(_S307)
            {
                float3  _S380 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_0 = true;
                mid_0 = _S380;
                break;
            }
            if(camera_model_4 == int(3))
            {
                float _S381 = _S379.x;
                if((F32_abs((_S381))) > 3.14159274101257324f)
                {
                    ok_0 = true;
                }
                else
                {
                    ok_0 = (F32_abs((_S379.y))) > 1.57079637050628662f;
                }
                if(ok_0)
                {
                    int3  _S382 = make_int3 (int(0));
                    float3  _S383 = make_float3 ((float)_S382.x, (float)_S382.y, (float)_S382.z);
                    ok_0 = false;
                    mid_0 = _S383;
                    break;
                }
                float lat_8 = _S379.y;
                float cl_8 = (F32_cos((lat_8)));
                float3  _S384 = make_float3 (cl_8 * (F32_sin((_S381))), (F32_sin((lat_8))), cl_8 * (F32_cos((_S381))));
                ok_0 = true;
                mid_0 = _S384;
                break;
            }
            float2  uv_u_8;
            bool _S385 = undistort_point_0(_S379, dist_coeffs_14, int(8), &uv_u_8);
            if(!_S385)
            {
                int3  _S386 = make_int3 (int(0));
                float3  _S387 = make_float3 ((float)_S386.x, (float)_S386.y, (float)_S386.z);
                ok_0 = false;
                mid_0 = _S387;
                break;
            }
            float2  _S388 = uv_u_8;
            if(camera_model_4 == int(1))
            {
                float r_26 = length_0(_S388);
                if(r_26 >= 3.14159274101257324f)
                {
                    int3  _S389 = make_int3 (int(0));
                    float3  _S390 = make_float3 ((float)_S389.x, (float)_S389.y, (float)_S389.z);
                    ok_0 = false;
                    mid_0 = _S390;
                    break;
                }
                if(r_26 < 0.00100000004749745f)
                {
                    s_3 = 1.0f - r_26 * r_26 / 6.0f;
                }
                else
                {
                    s_3 = (F32_sin((r_26))) / r_26;
                }
                mid_0 = make_float3 ((_S388 * make_float2 (s_3)).x, (_S388 * make_float2 (s_3)).y, (F32_cos((r_26))));
            }
            else
            {
                if(camera_model_4 == int(2))
                {
                    float r_27 = length_0(_S388);
                    if(r_27 >= 2.0f)
                    {
                        int3  _S391 = make_int3 (int(0));
                        float3  _S392 = make_float3 ((float)_S391.x, (float)_S391.y, (float)_S391.z);
                        ok_0 = false;
                        mid_0 = _S392;
                        break;
                    }
                    mid_0 = make_float3 ((_S388 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_27 * r_27)))))))).x, (_S388 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_27 * r_27)))))))).y, 1.0f - 0.5f * r_27 * r_27);
                }
                else
                {
                    mid_0 = make_float3 (_S388.x, _S388.y, 1.0f);
                }
            }
            float3  _S393 = normalize_0(mid_0);
            ok_0 = true;
            mid_0 = _S393;
            break;
        }
    }
    else
    {
        ok_0 = false;
    }
    float3  along_1 = r_15[int(2)] - r_15[int(1)];
    float3  _S394 = cross_0(r_15[int(1)], along_1);
    n_0[int(1)] = _S394;
    float3  chord_1 = normalize_0(r_15[int(1)] + r_15[int(2)]);
    if((dot_1(_S394, mid_0)) < 0.0f)
    {
        n_0[int(1)] = cross_0(mid_0 + (mid_0 - chord_1), along_1);
    }
    if(ok_0)
    {
        float2  _S395 = (make_float2 (0.5f) * (hi_0 + _S310) - _S304) / _S305;
        for(;;)
        {
            if(_S307)
            {
                float3  _S396 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_0 = true;
                mid_0 = _S396;
                break;
            }
            if(camera_model_4 == int(3))
            {
                float _S397 = _S395.x;
                if((F32_abs((_S397))) > 3.14159274101257324f)
                {
                    ok_0 = true;
                }
                else
                {
                    ok_0 = (F32_abs((_S395.y))) > 1.57079637050628662f;
                }
                if(ok_0)
                {
                    int3  _S398 = make_int3 (int(0));
                    float3  _S399 = make_float3 ((float)_S398.x, (float)_S398.y, (float)_S398.z);
                    ok_0 = false;
                    mid_0 = _S399;
                    break;
                }
                float lat_9 = _S395.y;
                float cl_9 = (F32_cos((lat_9)));
                float3  _S400 = make_float3 (cl_9 * (F32_sin((_S397))), (F32_sin((lat_9))), cl_9 * (F32_cos((_S397))));
                ok_0 = true;
                mid_0 = _S400;
                break;
            }
            float2  uv_u_9;
            bool _S401 = undistort_point_0(_S395, dist_coeffs_14, int(8), &uv_u_9);
            if(!_S401)
            {
                int3  _S402 = make_int3 (int(0));
                float3  _S403 = make_float3 ((float)_S402.x, (float)_S402.y, (float)_S402.z);
                ok_0 = false;
                mid_0 = _S403;
                break;
            }
            float2  _S404 = uv_u_9;
            if(camera_model_4 == int(1))
            {
                float r_28 = length_0(_S404);
                if(r_28 >= 3.14159274101257324f)
                {
                    int3  _S405 = make_int3 (int(0));
                    float3  _S406 = make_float3 ((float)_S405.x, (float)_S405.y, (float)_S405.z);
                    ok_0 = false;
                    mid_0 = _S406;
                    break;
                }
                if(r_28 < 0.00100000004749745f)
                {
                    s_3 = 1.0f - r_28 * r_28 / 6.0f;
                }
                else
                {
                    s_3 = (F32_sin((r_28))) / r_28;
                }
                mid_0 = make_float3 ((_S404 * make_float2 (s_3)).x, (_S404 * make_float2 (s_3)).y, (F32_cos((r_28))));
            }
            else
            {
                if(camera_model_4 == int(2))
                {
                    float r_29 = length_0(_S404);
                    if(r_29 >= 2.0f)
                    {
                        int3  _S407 = make_int3 (int(0));
                        float3  _S408 = make_float3 ((float)_S407.x, (float)_S407.y, (float)_S407.z);
                        ok_0 = false;
                        mid_0 = _S408;
                        break;
                    }
                    mid_0 = make_float3 ((_S404 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_29 * r_29)))))))).x, (_S404 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_29 * r_29)))))))).y, 1.0f - 0.5f * r_29 * r_29);
                }
                else
                {
                    mid_0 = make_float3 (_S404.x, _S404.y, 1.0f);
                }
            }
            float3  _S409 = normalize_0(mid_0);
            ok_0 = true;
            mid_0 = _S409;
            break;
        }
    }
    else
    {
        ok_0 = false;
    }
    float3  along_2 = r_15[int(3)] - r_15[int(2)];
    float3  _S410 = cross_0(r_15[int(2)], along_2);
    n_0[int(2)] = _S410;
    float3  chord_2 = normalize_0(r_15[int(2)] + r_15[int(3)]);
    if((dot_1(_S410, mid_0)) < 0.0f)
    {
        n_0[int(2)] = cross_0(mid_0 + (mid_0 - chord_2), along_2);
    }
    if(ok_0)
    {
        float2  _S411 = (make_float2 (0.5f) * (_S310 + lo_0) - _S304) / _S305;
        for(;;)
        {
            if(_S307)
            {
                float3  _S412 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_0 = true;
                mid_0 = _S412;
                break;
            }
            if(camera_model_4 == int(3))
            {
                float _S413 = _S411.x;
                if((F32_abs((_S413))) > 3.14159274101257324f)
                {
                    ok_0 = true;
                }
                else
                {
                    ok_0 = (F32_abs((_S411.y))) > 1.57079637050628662f;
                }
                if(ok_0)
                {
                    int3  _S414 = make_int3 (int(0));
                    float3  _S415 = make_float3 ((float)_S414.x, (float)_S414.y, (float)_S414.z);
                    ok_0 = false;
                    mid_0 = _S415;
                    break;
                }
                float lat_10 = _S411.y;
                float cl_10 = (F32_cos((lat_10)));
                float3  _S416 = make_float3 (cl_10 * (F32_sin((_S413))), (F32_sin((lat_10))), cl_10 * (F32_cos((_S413))));
                ok_0 = true;
                mid_0 = _S416;
                break;
            }
            float2  uv_u_10;
            bool _S417 = undistort_point_0(_S411, dist_coeffs_14, int(8), &uv_u_10);
            if(!_S417)
            {
                int3  _S418 = make_int3 (int(0));
                float3  _S419 = make_float3 ((float)_S418.x, (float)_S418.y, (float)_S418.z);
                ok_0 = false;
                mid_0 = _S419;
                break;
            }
            float2  _S420 = uv_u_10;
            if(camera_model_4 == int(1))
            {
                float r_30 = length_0(_S420);
                if(r_30 >= 3.14159274101257324f)
                {
                    int3  _S421 = make_int3 (int(0));
                    float3  _S422 = make_float3 ((float)_S421.x, (float)_S421.y, (float)_S421.z);
                    ok_0 = false;
                    mid_0 = _S422;
                    break;
                }
                if(r_30 < 0.00100000004749745f)
                {
                    s_3 = 1.0f - r_30 * r_30 / 6.0f;
                }
                else
                {
                    s_3 = (F32_sin((r_30))) / r_30;
                }
                mid_0 = make_float3 ((_S420 * make_float2 (s_3)).x, (_S420 * make_float2 (s_3)).y, (F32_cos((r_30))));
            }
            else
            {
                if(camera_model_4 == int(2))
                {
                    float r_31 = length_0(_S420);
                    if(r_31 >= 2.0f)
                    {
                        int3  _S423 = make_int3 (int(0));
                        float3  _S424 = make_float3 ((float)_S423.x, (float)_S423.y, (float)_S423.z);
                        ok_0 = false;
                        mid_0 = _S424;
                        break;
                    }
                    mid_0 = make_float3 ((_S420 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_31 * r_31)))))))).x, (_S420 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_31 * r_31)))))))).y, 1.0f - 0.5f * r_31 * r_31);
                }
                else
                {
                    mid_0 = make_float3 (_S420.x, _S420.y, 1.0f);
                }
            }
            float3  _S425 = normalize_0(mid_0);
            ok_0 = true;
            mid_0 = _S425;
            break;
        }
    }
    else
    {
        ok_0 = false;
    }
    float3  along_3 = *_S306 - r_15[int(3)];
    float3  _S426 = cross_0(r_15[int(3)], along_3);
    n_0[int(3)] = _S426;
    float3  chord_3 = normalize_0(r_15[int(3)] + *_S306);
    if((dot_1(_S426, mid_0)) < 0.0f)
    {
        n_0[int(3)] = cross_0(mid_0 + (mid_0 - chord_3), along_3);
    }
    if(!ok_0)
    {
        return false;
    }
    FixedArray<float3 , 4>  q_4;
    float3  x_15 = cross_0(n_0[int(3)], n_0[int(0)]);
    float xx_0 = dot_1(x_15, x_15);
    if(xx_0 > 9.99999968265522539e-21f)
    {
        float _S427 = (F32_rsqrt((xx_0)));
        if((dot_1(x_15, *_S306)) < 0.0f)
        {
            s_3 = -1.0f;
        }
        else
        {
            s_3 = 1.0f;
        }
        mid_0 = x_15 * make_float3 (_S427 * s_3);
    }
    else
    {
        mid_0 = *_S306;
    }
    q_4[int(0)] = mid_0;
    float3  x_16 = cross_0(n_0[int(0)], n_0[int(1)]);
    float xx_1 = dot_1(x_16, x_16);
    if(xx_1 > 9.99999968265522539e-21f)
    {
        float _S428 = (F32_rsqrt((xx_1)));
        if((dot_1(x_16, r_15[int(1)])) < 0.0f)
        {
            s_3 = -1.0f;
        }
        else
        {
            s_3 = 1.0f;
        }
        mid_0 = x_16 * make_float3 (_S428 * s_3);
    }
    else
    {
        mid_0 = r_15[int(1)];
    }
    q_4[int(1)] = mid_0;
    float3  x_17 = cross_0(n_0[int(1)], n_0[int(2)]);
    float xx_2 = dot_1(x_17, x_17);
    if(xx_2 > 9.99999968265522539e-21f)
    {
        float _S429 = (F32_rsqrt((xx_2)));
        if((dot_1(x_17, r_15[int(2)])) < 0.0f)
        {
            s_3 = -1.0f;
        }
        else
        {
            s_3 = 1.0f;
        }
        mid_0 = x_17 * make_float3 (_S429 * s_3);
    }
    else
    {
        mid_0 = r_15[int(2)];
    }
    q_4[int(2)] = mid_0;
    float3  x_18 = cross_0(n_0[int(2)], n_0[int(3)]);
    float xx_3 = dot_1(x_18, x_18);
    if(xx_3 > 9.99999968265522539e-21f)
    {
        float _S430 = (F32_rsqrt((xx_3)));
        if((dot_1(x_18, r_15[int(3)])) < 0.0f)
        {
            s_3 = -1.0f;
        }
        else
        {
            s_3 = 1.0f;
        }
        mid_0 = x_18 * make_float3 (_S430 * s_3);
    }
    else
    {
        mid_0 = r_15[int(3)];
    }
    q_4[int(3)] = mid_0;
    *q0_0 = q_4[int(0)];
    *q1_0 = q_4[int(1)];
    *q2_0 = q_4[int(2)];
    *q3_0 = q_4[int(3)];
    return true;
}

inline __device__ bool pixel_rect_quad_1(int camera_model_5, float4  intrins_9, FixedArray<float, 4>  * dist_coeffs_15, float2  lo_1, float2  hi_1, float3  * q0_1, float3  * q1_1, float3  * q2_1, float3  * q3_1)
{
    bool ok_1;
    float s_4;
    float2  _S431;
    float2  _S432;
    float3  * _S433;
    bool _S434;
    float3  _S435 = make_float3 (0.0f);
    *q0_1 = _S435;
    *q1_1 = _S435;
    *q2_1 = *q0_1;
    *q3_1 = *q0_1;
    float2  _S436 = make_float2 (hi_1.x, lo_1.y);
    float2  _S437 = make_float2 (lo_1.x, hi_1.y);
    FixedArray<float3 , 4>  r_32;
    FixedArray<float3 , 4>  n_1;
    for(;;)
    {
        float2  _S438 = float2 {intrins_9.z, intrins_9.w};
        _S431 = _S438;
        float2  _S439 = lo_1 - _S438;
        float2  _S440 = float2 {intrins_9.x, intrins_9.y};
        _S432 = _S440;
        float2  _S441 = _S439 / _S440;
        _S433 = &r_32[int(0)];
        for(;;)
        {
            bool _S442 = camera_model_5 == int(4);
            _S434 = _S442;
            if(_S442)
            {
                r_32[int(0)] = make_float3 (0.0f, 0.0f, 1.0f);
                ok_1 = true;
                break;
            }
            if(camera_model_5 == int(3))
            {
                float _S443 = _S441.x;
                if((F32_abs((_S443))) > 3.14159274101257324f)
                {
                    ok_1 = true;
                }
                else
                {
                    ok_1 = (F32_abs((_S441.y))) > 1.57079637050628662f;
                }
                if(ok_1)
                {
                    int3  _S444 = make_int3 (int(0));
                    float3  _S445 = make_float3 ((float)_S444.x, (float)_S444.y, (float)_S444.z);
                    r_32[int(0)] = _S445;
                    ok_1 = false;
                    break;
                }
                float lat_11 = _S441.y;
                float cl_11 = (F32_cos((lat_11)));
                r_32[int(0)] = make_float3 (cl_11 * (F32_sin((_S443))), (F32_sin((lat_11))), cl_11 * (F32_cos((_S443))));
                ok_1 = true;
                break;
            }
            float2  uv_u_11;
            bool _S446 = undistort_point_1(_S441, dist_coeffs_15, int(8), &uv_u_11);
            if(!_S446)
            {
                int3  _S447 = make_int3 (int(0));
                float3  _S448 = make_float3 ((float)_S447.x, (float)_S447.y, (float)_S447.z);
                r_32[int(0)] = _S448;
                ok_1 = false;
                break;
            }
            float2  _S449 = uv_u_11;
            if(camera_model_5 == int(1))
            {
                float r_33 = length_0(_S449);
                if(r_33 >= 3.14159274101257324f)
                {
                    int3  _S450 = make_int3 (int(0));
                    float3  _S451 = make_float3 ((float)_S450.x, (float)_S450.y, (float)_S450.z);
                    r_32[int(0)] = _S451;
                    ok_1 = false;
                    break;
                }
                if(r_33 < 0.00100000004749745f)
                {
                    s_4 = 1.0f - r_33 * r_33 / 6.0f;
                }
                else
                {
                    s_4 = (F32_sin((r_33))) / r_33;
                }
                r_32[int(0)] = make_float3 ((_S449 * make_float2 (s_4)).x, (_S449 * make_float2 (s_4)).y, (F32_cos((r_33))));
            }
            else
            {
                if(camera_model_5 == int(2))
                {
                    float r_34 = length_0(_S449);
                    if(r_34 >= 2.0f)
                    {
                        int3  _S452 = make_int3 (int(0));
                        float3  _S453 = make_float3 ((float)_S452.x, (float)_S452.y, (float)_S452.z);
                        r_32[int(0)] = _S453;
                        ok_1 = false;
                        break;
                    }
                    r_32[int(0)] = make_float3 ((_S449 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_34 * r_34)))))))).x, (_S449 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_34 * r_34)))))))).y, 1.0f - 0.5f * r_34 * r_34);
                }
                else
                {
                    r_32[int(0)] = make_float3 (_S449.x, _S449.y, 1.0f);
                }
            }
            r_32[int(0)] = normalize_0(r_32[int(0)]);
            ok_1 = true;
            break;
        }
        if(ok_1)
        {
            float2  _S454 = (_S436 - _S438) / _S440;
            for(;;)
            {
                if(_S434)
                {
                    r_32[int(1)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_1 = true;
                    break;
                }
                if(camera_model_5 == int(3))
                {
                    float _S455 = _S454.x;
                    if((F32_abs((_S455))) > 3.14159274101257324f)
                    {
                        ok_1 = true;
                    }
                    else
                    {
                        ok_1 = (F32_abs((_S454.y))) > 1.57079637050628662f;
                    }
                    if(ok_1)
                    {
                        int3  _S456 = make_int3 (int(0));
                        float3  _S457 = make_float3 ((float)_S456.x, (float)_S456.y, (float)_S456.z);
                        r_32[int(1)] = _S457;
                        ok_1 = false;
                        break;
                    }
                    float lat_12 = _S454.y;
                    float cl_12 = (F32_cos((lat_12)));
                    r_32[int(1)] = make_float3 (cl_12 * (F32_sin((_S455))), (F32_sin((lat_12))), cl_12 * (F32_cos((_S455))));
                    ok_1 = true;
                    break;
                }
                float2  uv_u_12;
                bool _S458 = undistort_point_1(_S454, dist_coeffs_15, int(8), &uv_u_12);
                if(!_S458)
                {
                    int3  _S459 = make_int3 (int(0));
                    float3  _S460 = make_float3 ((float)_S459.x, (float)_S459.y, (float)_S459.z);
                    r_32[int(1)] = _S460;
                    ok_1 = false;
                    break;
                }
                float2  _S461 = uv_u_12;
                if(camera_model_5 == int(1))
                {
                    float r_35 = length_0(_S461);
                    if(r_35 >= 3.14159274101257324f)
                    {
                        int3  _S462 = make_int3 (int(0));
                        float3  _S463 = make_float3 ((float)_S462.x, (float)_S462.y, (float)_S462.z);
                        r_32[int(1)] = _S463;
                        ok_1 = false;
                        break;
                    }
                    if(r_35 < 0.00100000004749745f)
                    {
                        s_4 = 1.0f - r_35 * r_35 / 6.0f;
                    }
                    else
                    {
                        s_4 = (F32_sin((r_35))) / r_35;
                    }
                    r_32[int(1)] = make_float3 ((_S461 * make_float2 (s_4)).x, (_S461 * make_float2 (s_4)).y, (F32_cos((r_35))));
                }
                else
                {
                    if(camera_model_5 == int(2))
                    {
                        float r_36 = length_0(_S461);
                        if(r_36 >= 2.0f)
                        {
                            int3  _S464 = make_int3 (int(0));
                            float3  _S465 = make_float3 ((float)_S464.x, (float)_S464.y, (float)_S464.z);
                            r_32[int(1)] = _S465;
                            ok_1 = false;
                            break;
                        }
                        r_32[int(1)] = make_float3 ((_S461 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_36 * r_36)))))))).x, (_S461 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_36 * r_36)))))))).y, 1.0f - 0.5f * r_36 * r_36);
                    }
                    else
                    {
                        r_32[int(1)] = make_float3 (_S461.x, _S461.y, 1.0f);
                    }
                }
                r_32[int(1)] = normalize_0(r_32[int(1)]);
                ok_1 = true;
                break;
            }
        }
        else
        {
            ok_1 = false;
        }
        if(ok_1)
        {
            float2  _S466 = (hi_1 - _S438) / _S440;
            for(;;)
            {
                if(_S434)
                {
                    r_32[int(2)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_1 = true;
                    break;
                }
                if(camera_model_5 == int(3))
                {
                    float _S467 = _S466.x;
                    if((F32_abs((_S467))) > 3.14159274101257324f)
                    {
                        ok_1 = true;
                    }
                    else
                    {
                        ok_1 = (F32_abs((_S466.y))) > 1.57079637050628662f;
                    }
                    if(ok_1)
                    {
                        int3  _S468 = make_int3 (int(0));
                        float3  _S469 = make_float3 ((float)_S468.x, (float)_S468.y, (float)_S468.z);
                        r_32[int(2)] = _S469;
                        ok_1 = false;
                        break;
                    }
                    float lat_13 = _S466.y;
                    float cl_13 = (F32_cos((lat_13)));
                    r_32[int(2)] = make_float3 (cl_13 * (F32_sin((_S467))), (F32_sin((lat_13))), cl_13 * (F32_cos((_S467))));
                    ok_1 = true;
                    break;
                }
                float2  uv_u_13;
                bool _S470 = undistort_point_1(_S466, dist_coeffs_15, int(8), &uv_u_13);
                if(!_S470)
                {
                    int3  _S471 = make_int3 (int(0));
                    float3  _S472 = make_float3 ((float)_S471.x, (float)_S471.y, (float)_S471.z);
                    r_32[int(2)] = _S472;
                    ok_1 = false;
                    break;
                }
                float2  _S473 = uv_u_13;
                if(camera_model_5 == int(1))
                {
                    float r_37 = length_0(_S473);
                    if(r_37 >= 3.14159274101257324f)
                    {
                        int3  _S474 = make_int3 (int(0));
                        float3  _S475 = make_float3 ((float)_S474.x, (float)_S474.y, (float)_S474.z);
                        r_32[int(2)] = _S475;
                        ok_1 = false;
                        break;
                    }
                    if(r_37 < 0.00100000004749745f)
                    {
                        s_4 = 1.0f - r_37 * r_37 / 6.0f;
                    }
                    else
                    {
                        s_4 = (F32_sin((r_37))) / r_37;
                    }
                    r_32[int(2)] = make_float3 ((_S473 * make_float2 (s_4)).x, (_S473 * make_float2 (s_4)).y, (F32_cos((r_37))));
                }
                else
                {
                    if(camera_model_5 == int(2))
                    {
                        float r_38 = length_0(_S473);
                        if(r_38 >= 2.0f)
                        {
                            int3  _S476 = make_int3 (int(0));
                            float3  _S477 = make_float3 ((float)_S476.x, (float)_S476.y, (float)_S476.z);
                            r_32[int(2)] = _S477;
                            ok_1 = false;
                            break;
                        }
                        r_32[int(2)] = make_float3 ((_S473 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_38 * r_38)))))))).x, (_S473 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_38 * r_38)))))))).y, 1.0f - 0.5f * r_38 * r_38);
                    }
                    else
                    {
                        r_32[int(2)] = make_float3 (_S473.x, _S473.y, 1.0f);
                    }
                }
                r_32[int(2)] = normalize_0(r_32[int(2)]);
                ok_1 = true;
                break;
            }
        }
        else
        {
            ok_1 = false;
        }
        if(ok_1)
        {
            float2  _S478 = (_S437 - _S438) / _S440;
            for(;;)
            {
                if(_S434)
                {
                    r_32[int(3)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_1 = true;
                    break;
                }
                if(camera_model_5 == int(3))
                {
                    float _S479 = _S478.x;
                    if((F32_abs((_S479))) > 3.14159274101257324f)
                    {
                        ok_1 = true;
                    }
                    else
                    {
                        ok_1 = (F32_abs((_S478.y))) > 1.57079637050628662f;
                    }
                    if(ok_1)
                    {
                        int3  _S480 = make_int3 (int(0));
                        float3  _S481 = make_float3 ((float)_S480.x, (float)_S480.y, (float)_S480.z);
                        r_32[int(3)] = _S481;
                        ok_1 = false;
                        break;
                    }
                    float lat_14 = _S478.y;
                    float cl_14 = (F32_cos((lat_14)));
                    r_32[int(3)] = make_float3 (cl_14 * (F32_sin((_S479))), (F32_sin((lat_14))), cl_14 * (F32_cos((_S479))));
                    ok_1 = true;
                    break;
                }
                float2  uv_u_14;
                bool _S482 = undistort_point_1(_S478, dist_coeffs_15, int(8), &uv_u_14);
                if(!_S482)
                {
                    int3  _S483 = make_int3 (int(0));
                    float3  _S484 = make_float3 ((float)_S483.x, (float)_S483.y, (float)_S483.z);
                    r_32[int(3)] = _S484;
                    ok_1 = false;
                    break;
                }
                float2  _S485 = uv_u_14;
                if(camera_model_5 == int(1))
                {
                    float r_39 = length_0(_S485);
                    if(r_39 >= 3.14159274101257324f)
                    {
                        int3  _S486 = make_int3 (int(0));
                        float3  _S487 = make_float3 ((float)_S486.x, (float)_S486.y, (float)_S486.z);
                        r_32[int(3)] = _S487;
                        ok_1 = false;
                        break;
                    }
                    if(r_39 < 0.00100000004749745f)
                    {
                        s_4 = 1.0f - r_39 * r_39 / 6.0f;
                    }
                    else
                    {
                        s_4 = (F32_sin((r_39))) / r_39;
                    }
                    r_32[int(3)] = make_float3 ((_S485 * make_float2 (s_4)).x, (_S485 * make_float2 (s_4)).y, (F32_cos((r_39))));
                }
                else
                {
                    if(camera_model_5 == int(2))
                    {
                        float r_40 = length_0(_S485);
                        if(r_40 >= 2.0f)
                        {
                            int3  _S488 = make_int3 (int(0));
                            float3  _S489 = make_float3 ((float)_S488.x, (float)_S488.y, (float)_S488.z);
                            r_32[int(3)] = _S489;
                            ok_1 = false;
                            break;
                        }
                        r_32[int(3)] = make_float3 ((_S485 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_40 * r_40)))))))).x, (_S485 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_40 * r_40)))))))).y, 1.0f - 0.5f * r_40 * r_40);
                    }
                    else
                    {
                        r_32[int(3)] = make_float3 (_S485.x, _S485.y, 1.0f);
                    }
                }
                r_32[int(3)] = normalize_0(r_32[int(3)]);
                ok_1 = true;
                break;
            }
        }
        else
        {
            ok_1 = false;
        }
        break;
    }
    if(ok_1)
    {
        ok_1 = (dot_1(*_S433, r_32[int(2)])) > 0.5f;
    }
    else
    {
        ok_1 = false;
    }
    if(ok_1)
    {
        ok_1 = (dot_1(r_32[int(1)], r_32[int(3)])) > 0.5f;
    }
    else
    {
        ok_1 = false;
    }
    float3  mid_1;
    if(ok_1)
    {
        float2  _S490 = (make_float2 (0.5f) * (lo_1 + _S436) - _S431) / _S432;
        for(;;)
        {
            if(_S434)
            {
                float3  _S491 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_1 = true;
                mid_1 = _S491;
                break;
            }
            if(camera_model_5 == int(3))
            {
                float _S492 = _S490.x;
                if((F32_abs((_S492))) > 3.14159274101257324f)
                {
                    ok_1 = true;
                }
                else
                {
                    ok_1 = (F32_abs((_S490.y))) > 1.57079637050628662f;
                }
                if(ok_1)
                {
                    int3  _S493 = make_int3 (int(0));
                    float3  _S494 = make_float3 ((float)_S493.x, (float)_S493.y, (float)_S493.z);
                    ok_1 = false;
                    mid_1 = _S494;
                    break;
                }
                float lat_15 = _S490.y;
                float cl_15 = (F32_cos((lat_15)));
                float3  _S495 = make_float3 (cl_15 * (F32_sin((_S492))), (F32_sin((lat_15))), cl_15 * (F32_cos((_S492))));
                ok_1 = true;
                mid_1 = _S495;
                break;
            }
            float2  uv_u_15;
            bool _S496 = undistort_point_1(_S490, dist_coeffs_15, int(8), &uv_u_15);
            if(!_S496)
            {
                int3  _S497 = make_int3 (int(0));
                float3  _S498 = make_float3 ((float)_S497.x, (float)_S497.y, (float)_S497.z);
                ok_1 = false;
                mid_1 = _S498;
                break;
            }
            float2  _S499 = uv_u_15;
            if(camera_model_5 == int(1))
            {
                float r_41 = length_0(_S499);
                if(r_41 >= 3.14159274101257324f)
                {
                    int3  _S500 = make_int3 (int(0));
                    float3  _S501 = make_float3 ((float)_S500.x, (float)_S500.y, (float)_S500.z);
                    ok_1 = false;
                    mid_1 = _S501;
                    break;
                }
                if(r_41 < 0.00100000004749745f)
                {
                    s_4 = 1.0f - r_41 * r_41 / 6.0f;
                }
                else
                {
                    s_4 = (F32_sin((r_41))) / r_41;
                }
                mid_1 = make_float3 ((_S499 * make_float2 (s_4)).x, (_S499 * make_float2 (s_4)).y, (F32_cos((r_41))));
            }
            else
            {
                if(camera_model_5 == int(2))
                {
                    float r_42 = length_0(_S499);
                    if(r_42 >= 2.0f)
                    {
                        int3  _S502 = make_int3 (int(0));
                        float3  _S503 = make_float3 ((float)_S502.x, (float)_S502.y, (float)_S502.z);
                        ok_1 = false;
                        mid_1 = _S503;
                        break;
                    }
                    mid_1 = make_float3 ((_S499 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_42 * r_42)))))))).x, (_S499 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_42 * r_42)))))))).y, 1.0f - 0.5f * r_42 * r_42);
                }
                else
                {
                    mid_1 = make_float3 (_S499.x, _S499.y, 1.0f);
                }
            }
            float3  _S504 = normalize_0(mid_1);
            ok_1 = true;
            mid_1 = _S504;
            break;
        }
    }
    else
    {
        ok_1 = false;
    }
    float3  along_4 = r_32[int(1)] - *_S433;
    float3  _S505 = cross_0(*_S433, along_4);
    n_1[int(0)] = _S505;
    float3  chord_4 = normalize_0(*_S433 + r_32[int(1)]);
    if((dot_1(_S505, mid_1)) < 0.0f)
    {
        n_1[int(0)] = cross_0(mid_1 + (mid_1 - chord_4), along_4);
    }
    if(ok_1)
    {
        float2  _S506 = (make_float2 (0.5f) * (_S436 + hi_1) - _S431) / _S432;
        for(;;)
        {
            if(_S434)
            {
                float3  _S507 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_1 = true;
                mid_1 = _S507;
                break;
            }
            if(camera_model_5 == int(3))
            {
                float _S508 = _S506.x;
                if((F32_abs((_S508))) > 3.14159274101257324f)
                {
                    ok_1 = true;
                }
                else
                {
                    ok_1 = (F32_abs((_S506.y))) > 1.57079637050628662f;
                }
                if(ok_1)
                {
                    int3  _S509 = make_int3 (int(0));
                    float3  _S510 = make_float3 ((float)_S509.x, (float)_S509.y, (float)_S509.z);
                    ok_1 = false;
                    mid_1 = _S510;
                    break;
                }
                float lat_16 = _S506.y;
                float cl_16 = (F32_cos((lat_16)));
                float3  _S511 = make_float3 (cl_16 * (F32_sin((_S508))), (F32_sin((lat_16))), cl_16 * (F32_cos((_S508))));
                ok_1 = true;
                mid_1 = _S511;
                break;
            }
            float2  uv_u_16;
            bool _S512 = undistort_point_1(_S506, dist_coeffs_15, int(8), &uv_u_16);
            if(!_S512)
            {
                int3  _S513 = make_int3 (int(0));
                float3  _S514 = make_float3 ((float)_S513.x, (float)_S513.y, (float)_S513.z);
                ok_1 = false;
                mid_1 = _S514;
                break;
            }
            float2  _S515 = uv_u_16;
            if(camera_model_5 == int(1))
            {
                float r_43 = length_0(_S515);
                if(r_43 >= 3.14159274101257324f)
                {
                    int3  _S516 = make_int3 (int(0));
                    float3  _S517 = make_float3 ((float)_S516.x, (float)_S516.y, (float)_S516.z);
                    ok_1 = false;
                    mid_1 = _S517;
                    break;
                }
                if(r_43 < 0.00100000004749745f)
                {
                    s_4 = 1.0f - r_43 * r_43 / 6.0f;
                }
                else
                {
                    s_4 = (F32_sin((r_43))) / r_43;
                }
                mid_1 = make_float3 ((_S515 * make_float2 (s_4)).x, (_S515 * make_float2 (s_4)).y, (F32_cos((r_43))));
            }
            else
            {
                if(camera_model_5 == int(2))
                {
                    float r_44 = length_0(_S515);
                    if(r_44 >= 2.0f)
                    {
                        int3  _S518 = make_int3 (int(0));
                        float3  _S519 = make_float3 ((float)_S518.x, (float)_S518.y, (float)_S518.z);
                        ok_1 = false;
                        mid_1 = _S519;
                        break;
                    }
                    mid_1 = make_float3 ((_S515 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_44 * r_44)))))))).x, (_S515 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_44 * r_44)))))))).y, 1.0f - 0.5f * r_44 * r_44);
                }
                else
                {
                    mid_1 = make_float3 (_S515.x, _S515.y, 1.0f);
                }
            }
            float3  _S520 = normalize_0(mid_1);
            ok_1 = true;
            mid_1 = _S520;
            break;
        }
    }
    else
    {
        ok_1 = false;
    }
    float3  along_5 = r_32[int(2)] - r_32[int(1)];
    float3  _S521 = cross_0(r_32[int(1)], along_5);
    n_1[int(1)] = _S521;
    float3  chord_5 = normalize_0(r_32[int(1)] + r_32[int(2)]);
    if((dot_1(_S521, mid_1)) < 0.0f)
    {
        n_1[int(1)] = cross_0(mid_1 + (mid_1 - chord_5), along_5);
    }
    if(ok_1)
    {
        float2  _S522 = (make_float2 (0.5f) * (hi_1 + _S437) - _S431) / _S432;
        for(;;)
        {
            if(_S434)
            {
                float3  _S523 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_1 = true;
                mid_1 = _S523;
                break;
            }
            if(camera_model_5 == int(3))
            {
                float _S524 = _S522.x;
                if((F32_abs((_S524))) > 3.14159274101257324f)
                {
                    ok_1 = true;
                }
                else
                {
                    ok_1 = (F32_abs((_S522.y))) > 1.57079637050628662f;
                }
                if(ok_1)
                {
                    int3  _S525 = make_int3 (int(0));
                    float3  _S526 = make_float3 ((float)_S525.x, (float)_S525.y, (float)_S525.z);
                    ok_1 = false;
                    mid_1 = _S526;
                    break;
                }
                float lat_17 = _S522.y;
                float cl_17 = (F32_cos((lat_17)));
                float3  _S527 = make_float3 (cl_17 * (F32_sin((_S524))), (F32_sin((lat_17))), cl_17 * (F32_cos((_S524))));
                ok_1 = true;
                mid_1 = _S527;
                break;
            }
            float2  uv_u_17;
            bool _S528 = undistort_point_1(_S522, dist_coeffs_15, int(8), &uv_u_17);
            if(!_S528)
            {
                int3  _S529 = make_int3 (int(0));
                float3  _S530 = make_float3 ((float)_S529.x, (float)_S529.y, (float)_S529.z);
                ok_1 = false;
                mid_1 = _S530;
                break;
            }
            float2  _S531 = uv_u_17;
            if(camera_model_5 == int(1))
            {
                float r_45 = length_0(_S531);
                if(r_45 >= 3.14159274101257324f)
                {
                    int3  _S532 = make_int3 (int(0));
                    float3  _S533 = make_float3 ((float)_S532.x, (float)_S532.y, (float)_S532.z);
                    ok_1 = false;
                    mid_1 = _S533;
                    break;
                }
                if(r_45 < 0.00100000004749745f)
                {
                    s_4 = 1.0f - r_45 * r_45 / 6.0f;
                }
                else
                {
                    s_4 = (F32_sin((r_45))) / r_45;
                }
                mid_1 = make_float3 ((_S531 * make_float2 (s_4)).x, (_S531 * make_float2 (s_4)).y, (F32_cos((r_45))));
            }
            else
            {
                if(camera_model_5 == int(2))
                {
                    float r_46 = length_0(_S531);
                    if(r_46 >= 2.0f)
                    {
                        int3  _S534 = make_int3 (int(0));
                        float3  _S535 = make_float3 ((float)_S534.x, (float)_S534.y, (float)_S534.z);
                        ok_1 = false;
                        mid_1 = _S535;
                        break;
                    }
                    mid_1 = make_float3 ((_S531 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_46 * r_46)))))))).x, (_S531 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_46 * r_46)))))))).y, 1.0f - 0.5f * r_46 * r_46);
                }
                else
                {
                    mid_1 = make_float3 (_S531.x, _S531.y, 1.0f);
                }
            }
            float3  _S536 = normalize_0(mid_1);
            ok_1 = true;
            mid_1 = _S536;
            break;
        }
    }
    else
    {
        ok_1 = false;
    }
    float3  along_6 = r_32[int(3)] - r_32[int(2)];
    float3  _S537 = cross_0(r_32[int(2)], along_6);
    n_1[int(2)] = _S537;
    float3  chord_6 = normalize_0(r_32[int(2)] + r_32[int(3)]);
    if((dot_1(_S537, mid_1)) < 0.0f)
    {
        n_1[int(2)] = cross_0(mid_1 + (mid_1 - chord_6), along_6);
    }
    if(ok_1)
    {
        float2  _S538 = (make_float2 (0.5f) * (_S437 + lo_1) - _S431) / _S432;
        for(;;)
        {
            if(_S434)
            {
                float3  _S539 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_1 = true;
                mid_1 = _S539;
                break;
            }
            if(camera_model_5 == int(3))
            {
                float _S540 = _S538.x;
                if((F32_abs((_S540))) > 3.14159274101257324f)
                {
                    ok_1 = true;
                }
                else
                {
                    ok_1 = (F32_abs((_S538.y))) > 1.57079637050628662f;
                }
                if(ok_1)
                {
                    int3  _S541 = make_int3 (int(0));
                    float3  _S542 = make_float3 ((float)_S541.x, (float)_S541.y, (float)_S541.z);
                    ok_1 = false;
                    mid_1 = _S542;
                    break;
                }
                float lat_18 = _S538.y;
                float cl_18 = (F32_cos((lat_18)));
                float3  _S543 = make_float3 (cl_18 * (F32_sin((_S540))), (F32_sin((lat_18))), cl_18 * (F32_cos((_S540))));
                ok_1 = true;
                mid_1 = _S543;
                break;
            }
            float2  uv_u_18;
            bool _S544 = undistort_point_1(_S538, dist_coeffs_15, int(8), &uv_u_18);
            if(!_S544)
            {
                int3  _S545 = make_int3 (int(0));
                float3  _S546 = make_float3 ((float)_S545.x, (float)_S545.y, (float)_S545.z);
                ok_1 = false;
                mid_1 = _S546;
                break;
            }
            float2  _S547 = uv_u_18;
            if(camera_model_5 == int(1))
            {
                float r_47 = length_0(_S547);
                if(r_47 >= 3.14159274101257324f)
                {
                    int3  _S548 = make_int3 (int(0));
                    float3  _S549 = make_float3 ((float)_S548.x, (float)_S548.y, (float)_S548.z);
                    ok_1 = false;
                    mid_1 = _S549;
                    break;
                }
                if(r_47 < 0.00100000004749745f)
                {
                    s_4 = 1.0f - r_47 * r_47 / 6.0f;
                }
                else
                {
                    s_4 = (F32_sin((r_47))) / r_47;
                }
                mid_1 = make_float3 ((_S547 * make_float2 (s_4)).x, (_S547 * make_float2 (s_4)).y, (F32_cos((r_47))));
            }
            else
            {
                if(camera_model_5 == int(2))
                {
                    float r_48 = length_0(_S547);
                    if(r_48 >= 2.0f)
                    {
                        int3  _S550 = make_int3 (int(0));
                        float3  _S551 = make_float3 ((float)_S550.x, (float)_S550.y, (float)_S550.z);
                        ok_1 = false;
                        mid_1 = _S551;
                        break;
                    }
                    mid_1 = make_float3 ((_S547 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_48 * r_48)))))))).x, (_S547 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_48 * r_48)))))))).y, 1.0f - 0.5f * r_48 * r_48);
                }
                else
                {
                    mid_1 = make_float3 (_S547.x, _S547.y, 1.0f);
                }
            }
            float3  _S552 = normalize_0(mid_1);
            ok_1 = true;
            mid_1 = _S552;
            break;
        }
    }
    else
    {
        ok_1 = false;
    }
    float3  along_7 = *_S433 - r_32[int(3)];
    float3  _S553 = cross_0(r_32[int(3)], along_7);
    n_1[int(3)] = _S553;
    float3  chord_7 = normalize_0(r_32[int(3)] + *_S433);
    if((dot_1(_S553, mid_1)) < 0.0f)
    {
        n_1[int(3)] = cross_0(mid_1 + (mid_1 - chord_7), along_7);
    }
    if(!ok_1)
    {
        return false;
    }
    FixedArray<float3 , 4>  q_5;
    float3  x_19 = cross_0(n_1[int(3)], n_1[int(0)]);
    float xx_4 = dot_1(x_19, x_19);
    if(xx_4 > 9.99999968265522539e-21f)
    {
        float _S554 = (F32_rsqrt((xx_4)));
        if((dot_1(x_19, *_S433)) < 0.0f)
        {
            s_4 = -1.0f;
        }
        else
        {
            s_4 = 1.0f;
        }
        mid_1 = x_19 * make_float3 (_S554 * s_4);
    }
    else
    {
        mid_1 = *_S433;
    }
    q_5[int(0)] = mid_1;
    float3  x_20 = cross_0(n_1[int(0)], n_1[int(1)]);
    float xx_5 = dot_1(x_20, x_20);
    if(xx_5 > 9.99999968265522539e-21f)
    {
        float _S555 = (F32_rsqrt((xx_5)));
        if((dot_1(x_20, r_32[int(1)])) < 0.0f)
        {
            s_4 = -1.0f;
        }
        else
        {
            s_4 = 1.0f;
        }
        mid_1 = x_20 * make_float3 (_S555 * s_4);
    }
    else
    {
        mid_1 = r_32[int(1)];
    }
    q_5[int(1)] = mid_1;
    float3  x_21 = cross_0(n_1[int(1)], n_1[int(2)]);
    float xx_6 = dot_1(x_21, x_21);
    if(xx_6 > 9.99999968265522539e-21f)
    {
        float _S556 = (F32_rsqrt((xx_6)));
        if((dot_1(x_21, r_32[int(2)])) < 0.0f)
        {
            s_4 = -1.0f;
        }
        else
        {
            s_4 = 1.0f;
        }
        mid_1 = x_21 * make_float3 (_S556 * s_4);
    }
    else
    {
        mid_1 = r_32[int(2)];
    }
    q_5[int(2)] = mid_1;
    float3  x_22 = cross_0(n_1[int(2)], n_1[int(3)]);
    float xx_7 = dot_1(x_22, x_22);
    if(xx_7 > 9.99999968265522539e-21f)
    {
        float _S557 = (F32_rsqrt((xx_7)));
        if((dot_1(x_22, r_32[int(3)])) < 0.0f)
        {
            s_4 = -1.0f;
        }
        else
        {
            s_4 = 1.0f;
        }
        mid_1 = x_22 * make_float3 (_S557 * s_4);
    }
    else
    {
        mid_1 = r_32[int(3)];
    }
    q_5[int(3)] = mid_1;
    *q0_1 = q_5[int(0)];
    *q1_1 = q_5[int(1)];
    *q2_1 = q_5[int(2)];
    *q3_1 = q_5[int(3)];
    return true;
}

inline __device__ bool pixel_rect_quad_2(int camera_model_6, float4  intrins_10, FixedArray<float, 8>  * dist_coeffs_16, float2  lo_2, float2  hi_2, float3  * q0_2, float3  * q1_2, float3  * q2_2, float3  * q3_2)
{
    bool ok_2;
    float s_5;
    float2  _S558;
    float2  _S559;
    float3  * _S560;
    bool _S561;
    float3  _S562 = make_float3 (0.0f);
    *q0_2 = _S562;
    *q1_2 = _S562;
    *q2_2 = *q0_2;
    *q3_2 = *q0_2;
    float2  _S563 = make_float2 (hi_2.x, lo_2.y);
    float2  _S564 = make_float2 (lo_2.x, hi_2.y);
    FixedArray<float3 , 4>  r_49;
    FixedArray<float3 , 4>  n_2;
    for(;;)
    {
        float2  _S565 = float2 {intrins_10.z, intrins_10.w};
        _S558 = _S565;
        float2  _S566 = lo_2 - _S565;
        float2  _S567 = float2 {intrins_10.x, intrins_10.y};
        _S559 = _S567;
        float2  _S568 = _S566 / _S567;
        _S560 = &r_49[int(0)];
        for(;;)
        {
            bool _S569 = camera_model_6 == int(4);
            _S561 = _S569;
            if(_S569)
            {
                r_49[int(0)] = make_float3 (0.0f, 0.0f, 1.0f);
                ok_2 = true;
                break;
            }
            if(camera_model_6 == int(3))
            {
                float _S570 = _S568.x;
                if((F32_abs((_S570))) > 3.14159274101257324f)
                {
                    ok_2 = true;
                }
                else
                {
                    ok_2 = (F32_abs((_S568.y))) > 1.57079637050628662f;
                }
                if(ok_2)
                {
                    int3  _S571 = make_int3 (int(0));
                    float3  _S572 = make_float3 ((float)_S571.x, (float)_S571.y, (float)_S571.z);
                    r_49[int(0)] = _S572;
                    ok_2 = false;
                    break;
                }
                float lat_19 = _S568.y;
                float cl_19 = (F32_cos((lat_19)));
                r_49[int(0)] = make_float3 (cl_19 * (F32_sin((_S570))), (F32_sin((lat_19))), cl_19 * (F32_cos((_S570))));
                ok_2 = true;
                break;
            }
            float2  uv_u_19;
            bool _S573 = undistort_point_2(_S568, dist_coeffs_16, int(8), &uv_u_19);
            if(!_S573)
            {
                int3  _S574 = make_int3 (int(0));
                float3  _S575 = make_float3 ((float)_S574.x, (float)_S574.y, (float)_S574.z);
                r_49[int(0)] = _S575;
                ok_2 = false;
                break;
            }
            float2  _S576 = uv_u_19;
            if(camera_model_6 == int(1))
            {
                float r_50 = length_0(_S576);
                if(r_50 >= 3.14159274101257324f)
                {
                    int3  _S577 = make_int3 (int(0));
                    float3  _S578 = make_float3 ((float)_S577.x, (float)_S577.y, (float)_S577.z);
                    r_49[int(0)] = _S578;
                    ok_2 = false;
                    break;
                }
                if(r_50 < 0.00100000004749745f)
                {
                    s_5 = 1.0f - r_50 * r_50 / 6.0f;
                }
                else
                {
                    s_5 = (F32_sin((r_50))) / r_50;
                }
                r_49[int(0)] = make_float3 ((_S576 * make_float2 (s_5)).x, (_S576 * make_float2 (s_5)).y, (F32_cos((r_50))));
            }
            else
            {
                if(camera_model_6 == int(2))
                {
                    float r_51 = length_0(_S576);
                    if(r_51 >= 2.0f)
                    {
                        int3  _S579 = make_int3 (int(0));
                        float3  _S580 = make_float3 ((float)_S579.x, (float)_S579.y, (float)_S579.z);
                        r_49[int(0)] = _S580;
                        ok_2 = false;
                        break;
                    }
                    r_49[int(0)] = make_float3 ((_S576 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_51 * r_51)))))))).x, (_S576 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_51 * r_51)))))))).y, 1.0f - 0.5f * r_51 * r_51);
                }
                else
                {
                    r_49[int(0)] = make_float3 (_S576.x, _S576.y, 1.0f);
                }
            }
            r_49[int(0)] = normalize_0(r_49[int(0)]);
            ok_2 = true;
            break;
        }
        if(ok_2)
        {
            float2  _S581 = (_S563 - _S565) / _S567;
            for(;;)
            {
                if(_S561)
                {
                    r_49[int(1)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_2 = true;
                    break;
                }
                if(camera_model_6 == int(3))
                {
                    float _S582 = _S581.x;
                    if((F32_abs((_S582))) > 3.14159274101257324f)
                    {
                        ok_2 = true;
                    }
                    else
                    {
                        ok_2 = (F32_abs((_S581.y))) > 1.57079637050628662f;
                    }
                    if(ok_2)
                    {
                        int3  _S583 = make_int3 (int(0));
                        float3  _S584 = make_float3 ((float)_S583.x, (float)_S583.y, (float)_S583.z);
                        r_49[int(1)] = _S584;
                        ok_2 = false;
                        break;
                    }
                    float lat_20 = _S581.y;
                    float cl_20 = (F32_cos((lat_20)));
                    r_49[int(1)] = make_float3 (cl_20 * (F32_sin((_S582))), (F32_sin((lat_20))), cl_20 * (F32_cos((_S582))));
                    ok_2 = true;
                    break;
                }
                float2  uv_u_20;
                bool _S585 = undistort_point_2(_S581, dist_coeffs_16, int(8), &uv_u_20);
                if(!_S585)
                {
                    int3  _S586 = make_int3 (int(0));
                    float3  _S587 = make_float3 ((float)_S586.x, (float)_S586.y, (float)_S586.z);
                    r_49[int(1)] = _S587;
                    ok_2 = false;
                    break;
                }
                float2  _S588 = uv_u_20;
                if(camera_model_6 == int(1))
                {
                    float r_52 = length_0(_S588);
                    if(r_52 >= 3.14159274101257324f)
                    {
                        int3  _S589 = make_int3 (int(0));
                        float3  _S590 = make_float3 ((float)_S589.x, (float)_S589.y, (float)_S589.z);
                        r_49[int(1)] = _S590;
                        ok_2 = false;
                        break;
                    }
                    if(r_52 < 0.00100000004749745f)
                    {
                        s_5 = 1.0f - r_52 * r_52 / 6.0f;
                    }
                    else
                    {
                        s_5 = (F32_sin((r_52))) / r_52;
                    }
                    r_49[int(1)] = make_float3 ((_S588 * make_float2 (s_5)).x, (_S588 * make_float2 (s_5)).y, (F32_cos((r_52))));
                }
                else
                {
                    if(camera_model_6 == int(2))
                    {
                        float r_53 = length_0(_S588);
                        if(r_53 >= 2.0f)
                        {
                            int3  _S591 = make_int3 (int(0));
                            float3  _S592 = make_float3 ((float)_S591.x, (float)_S591.y, (float)_S591.z);
                            r_49[int(1)] = _S592;
                            ok_2 = false;
                            break;
                        }
                        r_49[int(1)] = make_float3 ((_S588 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_53 * r_53)))))))).x, (_S588 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_53 * r_53)))))))).y, 1.0f - 0.5f * r_53 * r_53);
                    }
                    else
                    {
                        r_49[int(1)] = make_float3 (_S588.x, _S588.y, 1.0f);
                    }
                }
                r_49[int(1)] = normalize_0(r_49[int(1)]);
                ok_2 = true;
                break;
            }
        }
        else
        {
            ok_2 = false;
        }
        if(ok_2)
        {
            float2  _S593 = (hi_2 - _S565) / _S567;
            for(;;)
            {
                if(_S561)
                {
                    r_49[int(2)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_2 = true;
                    break;
                }
                if(camera_model_6 == int(3))
                {
                    float _S594 = _S593.x;
                    if((F32_abs((_S594))) > 3.14159274101257324f)
                    {
                        ok_2 = true;
                    }
                    else
                    {
                        ok_2 = (F32_abs((_S593.y))) > 1.57079637050628662f;
                    }
                    if(ok_2)
                    {
                        int3  _S595 = make_int3 (int(0));
                        float3  _S596 = make_float3 ((float)_S595.x, (float)_S595.y, (float)_S595.z);
                        r_49[int(2)] = _S596;
                        ok_2 = false;
                        break;
                    }
                    float lat_21 = _S593.y;
                    float cl_21 = (F32_cos((lat_21)));
                    r_49[int(2)] = make_float3 (cl_21 * (F32_sin((_S594))), (F32_sin((lat_21))), cl_21 * (F32_cos((_S594))));
                    ok_2 = true;
                    break;
                }
                float2  uv_u_21;
                bool _S597 = undistort_point_2(_S593, dist_coeffs_16, int(8), &uv_u_21);
                if(!_S597)
                {
                    int3  _S598 = make_int3 (int(0));
                    float3  _S599 = make_float3 ((float)_S598.x, (float)_S598.y, (float)_S598.z);
                    r_49[int(2)] = _S599;
                    ok_2 = false;
                    break;
                }
                float2  _S600 = uv_u_21;
                if(camera_model_6 == int(1))
                {
                    float r_54 = length_0(_S600);
                    if(r_54 >= 3.14159274101257324f)
                    {
                        int3  _S601 = make_int3 (int(0));
                        float3  _S602 = make_float3 ((float)_S601.x, (float)_S601.y, (float)_S601.z);
                        r_49[int(2)] = _S602;
                        ok_2 = false;
                        break;
                    }
                    if(r_54 < 0.00100000004749745f)
                    {
                        s_5 = 1.0f - r_54 * r_54 / 6.0f;
                    }
                    else
                    {
                        s_5 = (F32_sin((r_54))) / r_54;
                    }
                    r_49[int(2)] = make_float3 ((_S600 * make_float2 (s_5)).x, (_S600 * make_float2 (s_5)).y, (F32_cos((r_54))));
                }
                else
                {
                    if(camera_model_6 == int(2))
                    {
                        float r_55 = length_0(_S600);
                        if(r_55 >= 2.0f)
                        {
                            int3  _S603 = make_int3 (int(0));
                            float3  _S604 = make_float3 ((float)_S603.x, (float)_S603.y, (float)_S603.z);
                            r_49[int(2)] = _S604;
                            ok_2 = false;
                            break;
                        }
                        r_49[int(2)] = make_float3 ((_S600 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_55 * r_55)))))))).x, (_S600 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_55 * r_55)))))))).y, 1.0f - 0.5f * r_55 * r_55);
                    }
                    else
                    {
                        r_49[int(2)] = make_float3 (_S600.x, _S600.y, 1.0f);
                    }
                }
                r_49[int(2)] = normalize_0(r_49[int(2)]);
                ok_2 = true;
                break;
            }
        }
        else
        {
            ok_2 = false;
        }
        if(ok_2)
        {
            float2  _S605 = (_S564 - _S565) / _S567;
            for(;;)
            {
                if(_S561)
                {
                    r_49[int(3)] = make_float3 (0.0f, 0.0f, 1.0f);
                    ok_2 = true;
                    break;
                }
                if(camera_model_6 == int(3))
                {
                    float _S606 = _S605.x;
                    if((F32_abs((_S606))) > 3.14159274101257324f)
                    {
                        ok_2 = true;
                    }
                    else
                    {
                        ok_2 = (F32_abs((_S605.y))) > 1.57079637050628662f;
                    }
                    if(ok_2)
                    {
                        int3  _S607 = make_int3 (int(0));
                        float3  _S608 = make_float3 ((float)_S607.x, (float)_S607.y, (float)_S607.z);
                        r_49[int(3)] = _S608;
                        ok_2 = false;
                        break;
                    }
                    float lat_22 = _S605.y;
                    float cl_22 = (F32_cos((lat_22)));
                    r_49[int(3)] = make_float3 (cl_22 * (F32_sin((_S606))), (F32_sin((lat_22))), cl_22 * (F32_cos((_S606))));
                    ok_2 = true;
                    break;
                }
                float2  uv_u_22;
                bool _S609 = undistort_point_2(_S605, dist_coeffs_16, int(8), &uv_u_22);
                if(!_S609)
                {
                    int3  _S610 = make_int3 (int(0));
                    float3  _S611 = make_float3 ((float)_S610.x, (float)_S610.y, (float)_S610.z);
                    r_49[int(3)] = _S611;
                    ok_2 = false;
                    break;
                }
                float2  _S612 = uv_u_22;
                if(camera_model_6 == int(1))
                {
                    float r_56 = length_0(_S612);
                    if(r_56 >= 3.14159274101257324f)
                    {
                        int3  _S613 = make_int3 (int(0));
                        float3  _S614 = make_float3 ((float)_S613.x, (float)_S613.y, (float)_S613.z);
                        r_49[int(3)] = _S614;
                        ok_2 = false;
                        break;
                    }
                    if(r_56 < 0.00100000004749745f)
                    {
                        s_5 = 1.0f - r_56 * r_56 / 6.0f;
                    }
                    else
                    {
                        s_5 = (F32_sin((r_56))) / r_56;
                    }
                    r_49[int(3)] = make_float3 ((_S612 * make_float2 (s_5)).x, (_S612 * make_float2 (s_5)).y, (F32_cos((r_56))));
                }
                else
                {
                    if(camera_model_6 == int(2))
                    {
                        float r_57 = length_0(_S612);
                        if(r_57 >= 2.0f)
                        {
                            int3  _S615 = make_int3 (int(0));
                            float3  _S616 = make_float3 ((float)_S615.x, (float)_S615.y, (float)_S615.z);
                            r_49[int(3)] = _S616;
                            ok_2 = false;
                            break;
                        }
                        r_49[int(3)] = make_float3 ((_S612 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_57 * r_57)))))))).x, (_S612 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_57 * r_57)))))))).y, 1.0f - 0.5f * r_57 * r_57);
                    }
                    else
                    {
                        r_49[int(3)] = make_float3 (_S612.x, _S612.y, 1.0f);
                    }
                }
                r_49[int(3)] = normalize_0(r_49[int(3)]);
                ok_2 = true;
                break;
            }
        }
        else
        {
            ok_2 = false;
        }
        break;
    }
    if(ok_2)
    {
        ok_2 = (dot_1(*_S560, r_49[int(2)])) > 0.5f;
    }
    else
    {
        ok_2 = false;
    }
    if(ok_2)
    {
        ok_2 = (dot_1(r_49[int(1)], r_49[int(3)])) > 0.5f;
    }
    else
    {
        ok_2 = false;
    }
    float3  mid_2;
    if(ok_2)
    {
        float2  _S617 = (make_float2 (0.5f) * (lo_2 + _S563) - _S558) / _S559;
        for(;;)
        {
            if(_S561)
            {
                float3  _S618 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_2 = true;
                mid_2 = _S618;
                break;
            }
            if(camera_model_6 == int(3))
            {
                float _S619 = _S617.x;
                if((F32_abs((_S619))) > 3.14159274101257324f)
                {
                    ok_2 = true;
                }
                else
                {
                    ok_2 = (F32_abs((_S617.y))) > 1.57079637050628662f;
                }
                if(ok_2)
                {
                    int3  _S620 = make_int3 (int(0));
                    float3  _S621 = make_float3 ((float)_S620.x, (float)_S620.y, (float)_S620.z);
                    ok_2 = false;
                    mid_2 = _S621;
                    break;
                }
                float lat_23 = _S617.y;
                float cl_23 = (F32_cos((lat_23)));
                float3  _S622 = make_float3 (cl_23 * (F32_sin((_S619))), (F32_sin((lat_23))), cl_23 * (F32_cos((_S619))));
                ok_2 = true;
                mid_2 = _S622;
                break;
            }
            float2  uv_u_23;
            bool _S623 = undistort_point_2(_S617, dist_coeffs_16, int(8), &uv_u_23);
            if(!_S623)
            {
                int3  _S624 = make_int3 (int(0));
                float3  _S625 = make_float3 ((float)_S624.x, (float)_S624.y, (float)_S624.z);
                ok_2 = false;
                mid_2 = _S625;
                break;
            }
            float2  _S626 = uv_u_23;
            if(camera_model_6 == int(1))
            {
                float r_58 = length_0(_S626);
                if(r_58 >= 3.14159274101257324f)
                {
                    int3  _S627 = make_int3 (int(0));
                    float3  _S628 = make_float3 ((float)_S627.x, (float)_S627.y, (float)_S627.z);
                    ok_2 = false;
                    mid_2 = _S628;
                    break;
                }
                if(r_58 < 0.00100000004749745f)
                {
                    s_5 = 1.0f - r_58 * r_58 / 6.0f;
                }
                else
                {
                    s_5 = (F32_sin((r_58))) / r_58;
                }
                mid_2 = make_float3 ((_S626 * make_float2 (s_5)).x, (_S626 * make_float2 (s_5)).y, (F32_cos((r_58))));
            }
            else
            {
                if(camera_model_6 == int(2))
                {
                    float r_59 = length_0(_S626);
                    if(r_59 >= 2.0f)
                    {
                        int3  _S629 = make_int3 (int(0));
                        float3  _S630 = make_float3 ((float)_S629.x, (float)_S629.y, (float)_S629.z);
                        ok_2 = false;
                        mid_2 = _S630;
                        break;
                    }
                    mid_2 = make_float3 ((_S626 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_59 * r_59)))))))).x, (_S626 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_59 * r_59)))))))).y, 1.0f - 0.5f * r_59 * r_59);
                }
                else
                {
                    mid_2 = make_float3 (_S626.x, _S626.y, 1.0f);
                }
            }
            float3  _S631 = normalize_0(mid_2);
            ok_2 = true;
            mid_2 = _S631;
            break;
        }
    }
    else
    {
        ok_2 = false;
    }
    float3  along_8 = r_49[int(1)] - *_S560;
    float3  _S632 = cross_0(*_S560, along_8);
    n_2[int(0)] = _S632;
    float3  chord_8 = normalize_0(*_S560 + r_49[int(1)]);
    if((dot_1(_S632, mid_2)) < 0.0f)
    {
        n_2[int(0)] = cross_0(mid_2 + (mid_2 - chord_8), along_8);
    }
    if(ok_2)
    {
        float2  _S633 = (make_float2 (0.5f) * (_S563 + hi_2) - _S558) / _S559;
        for(;;)
        {
            if(_S561)
            {
                float3  _S634 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_2 = true;
                mid_2 = _S634;
                break;
            }
            if(camera_model_6 == int(3))
            {
                float _S635 = _S633.x;
                if((F32_abs((_S635))) > 3.14159274101257324f)
                {
                    ok_2 = true;
                }
                else
                {
                    ok_2 = (F32_abs((_S633.y))) > 1.57079637050628662f;
                }
                if(ok_2)
                {
                    int3  _S636 = make_int3 (int(0));
                    float3  _S637 = make_float3 ((float)_S636.x, (float)_S636.y, (float)_S636.z);
                    ok_2 = false;
                    mid_2 = _S637;
                    break;
                }
                float lat_24 = _S633.y;
                float cl_24 = (F32_cos((lat_24)));
                float3  _S638 = make_float3 (cl_24 * (F32_sin((_S635))), (F32_sin((lat_24))), cl_24 * (F32_cos((_S635))));
                ok_2 = true;
                mid_2 = _S638;
                break;
            }
            float2  uv_u_24;
            bool _S639 = undistort_point_2(_S633, dist_coeffs_16, int(8), &uv_u_24);
            if(!_S639)
            {
                int3  _S640 = make_int3 (int(0));
                float3  _S641 = make_float3 ((float)_S640.x, (float)_S640.y, (float)_S640.z);
                ok_2 = false;
                mid_2 = _S641;
                break;
            }
            float2  _S642 = uv_u_24;
            if(camera_model_6 == int(1))
            {
                float r_60 = length_0(_S642);
                if(r_60 >= 3.14159274101257324f)
                {
                    int3  _S643 = make_int3 (int(0));
                    float3  _S644 = make_float3 ((float)_S643.x, (float)_S643.y, (float)_S643.z);
                    ok_2 = false;
                    mid_2 = _S644;
                    break;
                }
                if(r_60 < 0.00100000004749745f)
                {
                    s_5 = 1.0f - r_60 * r_60 / 6.0f;
                }
                else
                {
                    s_5 = (F32_sin((r_60))) / r_60;
                }
                mid_2 = make_float3 ((_S642 * make_float2 (s_5)).x, (_S642 * make_float2 (s_5)).y, (F32_cos((r_60))));
            }
            else
            {
                if(camera_model_6 == int(2))
                {
                    float r_61 = length_0(_S642);
                    if(r_61 >= 2.0f)
                    {
                        int3  _S645 = make_int3 (int(0));
                        float3  _S646 = make_float3 ((float)_S645.x, (float)_S645.y, (float)_S645.z);
                        ok_2 = false;
                        mid_2 = _S646;
                        break;
                    }
                    mid_2 = make_float3 ((_S642 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_61 * r_61)))))))).x, (_S642 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_61 * r_61)))))))).y, 1.0f - 0.5f * r_61 * r_61);
                }
                else
                {
                    mid_2 = make_float3 (_S642.x, _S642.y, 1.0f);
                }
            }
            float3  _S647 = normalize_0(mid_2);
            ok_2 = true;
            mid_2 = _S647;
            break;
        }
    }
    else
    {
        ok_2 = false;
    }
    float3  along_9 = r_49[int(2)] - r_49[int(1)];
    float3  _S648 = cross_0(r_49[int(1)], along_9);
    n_2[int(1)] = _S648;
    float3  chord_9 = normalize_0(r_49[int(1)] + r_49[int(2)]);
    if((dot_1(_S648, mid_2)) < 0.0f)
    {
        n_2[int(1)] = cross_0(mid_2 + (mid_2 - chord_9), along_9);
    }
    if(ok_2)
    {
        float2  _S649 = (make_float2 (0.5f) * (hi_2 + _S564) - _S558) / _S559;
        for(;;)
        {
            if(_S561)
            {
                float3  _S650 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_2 = true;
                mid_2 = _S650;
                break;
            }
            if(camera_model_6 == int(3))
            {
                float _S651 = _S649.x;
                if((F32_abs((_S651))) > 3.14159274101257324f)
                {
                    ok_2 = true;
                }
                else
                {
                    ok_2 = (F32_abs((_S649.y))) > 1.57079637050628662f;
                }
                if(ok_2)
                {
                    int3  _S652 = make_int3 (int(0));
                    float3  _S653 = make_float3 ((float)_S652.x, (float)_S652.y, (float)_S652.z);
                    ok_2 = false;
                    mid_2 = _S653;
                    break;
                }
                float lat_25 = _S649.y;
                float cl_25 = (F32_cos((lat_25)));
                float3  _S654 = make_float3 (cl_25 * (F32_sin((_S651))), (F32_sin((lat_25))), cl_25 * (F32_cos((_S651))));
                ok_2 = true;
                mid_2 = _S654;
                break;
            }
            float2  uv_u_25;
            bool _S655 = undistort_point_2(_S649, dist_coeffs_16, int(8), &uv_u_25);
            if(!_S655)
            {
                int3  _S656 = make_int3 (int(0));
                float3  _S657 = make_float3 ((float)_S656.x, (float)_S656.y, (float)_S656.z);
                ok_2 = false;
                mid_2 = _S657;
                break;
            }
            float2  _S658 = uv_u_25;
            if(camera_model_6 == int(1))
            {
                float r_62 = length_0(_S658);
                if(r_62 >= 3.14159274101257324f)
                {
                    int3  _S659 = make_int3 (int(0));
                    float3  _S660 = make_float3 ((float)_S659.x, (float)_S659.y, (float)_S659.z);
                    ok_2 = false;
                    mid_2 = _S660;
                    break;
                }
                if(r_62 < 0.00100000004749745f)
                {
                    s_5 = 1.0f - r_62 * r_62 / 6.0f;
                }
                else
                {
                    s_5 = (F32_sin((r_62))) / r_62;
                }
                mid_2 = make_float3 ((_S658 * make_float2 (s_5)).x, (_S658 * make_float2 (s_5)).y, (F32_cos((r_62))));
            }
            else
            {
                if(camera_model_6 == int(2))
                {
                    float r_63 = length_0(_S658);
                    if(r_63 >= 2.0f)
                    {
                        int3  _S661 = make_int3 (int(0));
                        float3  _S662 = make_float3 ((float)_S661.x, (float)_S661.y, (float)_S661.z);
                        ok_2 = false;
                        mid_2 = _S662;
                        break;
                    }
                    mid_2 = make_float3 ((_S658 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_63 * r_63)))))))).x, (_S658 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_63 * r_63)))))))).y, 1.0f - 0.5f * r_63 * r_63);
                }
                else
                {
                    mid_2 = make_float3 (_S658.x, _S658.y, 1.0f);
                }
            }
            float3  _S663 = normalize_0(mid_2);
            ok_2 = true;
            mid_2 = _S663;
            break;
        }
    }
    else
    {
        ok_2 = false;
    }
    float3  along_10 = r_49[int(3)] - r_49[int(2)];
    float3  _S664 = cross_0(r_49[int(2)], along_10);
    n_2[int(2)] = _S664;
    float3  chord_10 = normalize_0(r_49[int(2)] + r_49[int(3)]);
    if((dot_1(_S664, mid_2)) < 0.0f)
    {
        n_2[int(2)] = cross_0(mid_2 + (mid_2 - chord_10), along_10);
    }
    if(ok_2)
    {
        float2  _S665 = (make_float2 (0.5f) * (_S564 + lo_2) - _S558) / _S559;
        for(;;)
        {
            if(_S561)
            {
                float3  _S666 = make_float3 (0.0f, 0.0f, 1.0f);
                ok_2 = true;
                mid_2 = _S666;
                break;
            }
            if(camera_model_6 == int(3))
            {
                float _S667 = _S665.x;
                if((F32_abs((_S667))) > 3.14159274101257324f)
                {
                    ok_2 = true;
                }
                else
                {
                    ok_2 = (F32_abs((_S665.y))) > 1.57079637050628662f;
                }
                if(ok_2)
                {
                    int3  _S668 = make_int3 (int(0));
                    float3  _S669 = make_float3 ((float)_S668.x, (float)_S668.y, (float)_S668.z);
                    ok_2 = false;
                    mid_2 = _S669;
                    break;
                }
                float lat_26 = _S665.y;
                float cl_26 = (F32_cos((lat_26)));
                float3  _S670 = make_float3 (cl_26 * (F32_sin((_S667))), (F32_sin((lat_26))), cl_26 * (F32_cos((_S667))));
                ok_2 = true;
                mid_2 = _S670;
                break;
            }
            float2  uv_u_26;
            bool _S671 = undistort_point_2(_S665, dist_coeffs_16, int(8), &uv_u_26);
            if(!_S671)
            {
                int3  _S672 = make_int3 (int(0));
                float3  _S673 = make_float3 ((float)_S672.x, (float)_S672.y, (float)_S672.z);
                ok_2 = false;
                mid_2 = _S673;
                break;
            }
            float2  _S674 = uv_u_26;
            if(camera_model_6 == int(1))
            {
                float r_64 = length_0(_S674);
                if(r_64 >= 3.14159274101257324f)
                {
                    int3  _S675 = make_int3 (int(0));
                    float3  _S676 = make_float3 ((float)_S675.x, (float)_S675.y, (float)_S675.z);
                    ok_2 = false;
                    mid_2 = _S676;
                    break;
                }
                if(r_64 < 0.00100000004749745f)
                {
                    s_5 = 1.0f - r_64 * r_64 / 6.0f;
                }
                else
                {
                    s_5 = (F32_sin((r_64))) / r_64;
                }
                mid_2 = make_float3 ((_S674 * make_float2 (s_5)).x, (_S674 * make_float2 (s_5)).y, (F32_cos((r_64))));
            }
            else
            {
                if(camera_model_6 == int(2))
                {
                    float r_65 = length_0(_S674);
                    if(r_65 >= 2.0f)
                    {
                        int3  _S677 = make_int3 (int(0));
                        float3  _S678 = make_float3 ((float)_S677.x, (float)_S677.y, (float)_S677.z);
                        ok_2 = false;
                        mid_2 = _S678;
                        break;
                    }
                    mid_2 = make_float3 ((_S674 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_65 * r_65)))))))).x, (_S674 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_65 * r_65)))))))).y, 1.0f - 0.5f * r_65 * r_65);
                }
                else
                {
                    mid_2 = make_float3 (_S674.x, _S674.y, 1.0f);
                }
            }
            float3  _S679 = normalize_0(mid_2);
            ok_2 = true;
            mid_2 = _S679;
            break;
        }
    }
    else
    {
        ok_2 = false;
    }
    float3  along_11 = *_S560 - r_49[int(3)];
    float3  _S680 = cross_0(r_49[int(3)], along_11);
    n_2[int(3)] = _S680;
    float3  chord_11 = normalize_0(r_49[int(3)] + *_S560);
    if((dot_1(_S680, mid_2)) < 0.0f)
    {
        n_2[int(3)] = cross_0(mid_2 + (mid_2 - chord_11), along_11);
    }
    if(!ok_2)
    {
        return false;
    }
    FixedArray<float3 , 4>  q_6;
    float3  x_23 = cross_0(n_2[int(3)], n_2[int(0)]);
    float xx_8 = dot_1(x_23, x_23);
    if(xx_8 > 9.99999968265522539e-21f)
    {
        float _S681 = (F32_rsqrt((xx_8)));
        if((dot_1(x_23, *_S560)) < 0.0f)
        {
            s_5 = -1.0f;
        }
        else
        {
            s_5 = 1.0f;
        }
        mid_2 = x_23 * make_float3 (_S681 * s_5);
    }
    else
    {
        mid_2 = *_S560;
    }
    q_6[int(0)] = mid_2;
    float3  x_24 = cross_0(n_2[int(0)], n_2[int(1)]);
    float xx_9 = dot_1(x_24, x_24);
    if(xx_9 > 9.99999968265522539e-21f)
    {
        float _S682 = (F32_rsqrt((xx_9)));
        if((dot_1(x_24, r_49[int(1)])) < 0.0f)
        {
            s_5 = -1.0f;
        }
        else
        {
            s_5 = 1.0f;
        }
        mid_2 = x_24 * make_float3 (_S682 * s_5);
    }
    else
    {
        mid_2 = r_49[int(1)];
    }
    q_6[int(1)] = mid_2;
    float3  x_25 = cross_0(n_2[int(1)], n_2[int(2)]);
    float xx_10 = dot_1(x_25, x_25);
    if(xx_10 > 9.99999968265522539e-21f)
    {
        float _S683 = (F32_rsqrt((xx_10)));
        if((dot_1(x_25, r_49[int(2)])) < 0.0f)
        {
            s_5 = -1.0f;
        }
        else
        {
            s_5 = 1.0f;
        }
        mid_2 = x_25 * make_float3 (_S683 * s_5);
    }
    else
    {
        mid_2 = r_49[int(2)];
    }
    q_6[int(2)] = mid_2;
    float3  x_26 = cross_0(n_2[int(2)], n_2[int(3)]);
    float xx_11 = dot_1(x_26, x_26);
    if(xx_11 > 9.99999968265522539e-21f)
    {
        float _S684 = (F32_rsqrt((xx_11)));
        if((dot_1(x_26, r_49[int(3)])) < 0.0f)
        {
            s_5 = -1.0f;
        }
        else
        {
            s_5 = 1.0f;
        }
        mid_2 = x_26 * make_float3 (_S684 * s_5);
    }
    else
    {
        mid_2 = r_49[int(3)];
    }
    q_6[int(3)] = mid_2;
    *q0_2 = q_6[int(0)];
    *q1_2 = q_6[int(1)];
    *q2_2 = q_6[int(2)];
    *q3_2 = q_6[int(3)];
    return true;
}

inline __device__ bool pixel_rect_quad_none(int camera_model_7, float4  intrins_11, FixedArray<float, 1>  dist_coeffs_17, float2  lo_3, float2  hi_3, float3  * q0_3, float3  * q1_3, float3  * q2_3, float3  * q3_3)
{
    FixedArray<float, 1>  _S685 = dist_coeffs_17;
    bool _S686 = pixel_rect_quad_0(camera_model_7, intrins_11, &_S685, lo_3, hi_3, q0_3, q1_3, q2_3, q3_3);
    return _S686;
}

inline __device__ bool is_valid_distortion_opencv(float2  uv_16, FixedArray<float, 4>  dist_coeffs_18)
{
    float2  _S687 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S688;
    (&_S688)->primal_0 = uv_16;
    (&_S688)->differential_0 = _S687;
    FixedArray<float, 4>  _S689 = dist_coeffs_18;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S690 = s_fwd_DistOpenCV_distort_0(&_S688, &_S689);
    float2  _S691 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S692;
    (&_S692)->primal_0 = uv_16;
    (&_S692)->differential_0 = _S691;
    FixedArray<float, 4>  _S693 = dist_coeffs_18;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S694 = s_fwd_DistOpenCV_distort_0(&_S692, &_S693);
    Matrix<float, 2, 2>  _S695 = transpose_1(makeMatrix<float, 2, 2> (_S690.differential_0, _S694.differential_0));
    float _S696 = (F32_min((determinant_0(_S695)), ((F32_min((_S695.rows[int(0)].x), (_S695.rows[int(1)].y))))));
    bool _S697;
    if(_S696 > 0.25f)
    {
        _S697 = _S696 < 4.0f;
    }
    else
    {
        _S697 = false;
    }
    if(_S697)
    {
        FixedArray<float, 4>  _S698 = dist_coeffs_18;
        float2  _S699 = DistOpenCV_distort_0(uv_16, &_S698);
        _S697 = (dot_0(uv_16, _S699)) >= 0.0f;
    }
    else
    {
        _S697 = false;
    }
    return _S697;
}

inline __device__ bool persp_proj_nav_opencv(float3  p_view_8, float4  intrins_12, FixedArray<float, 4>  dist_coeffs_19, float2  * uv_17)
{
    bool _S700;
    for(;;)
    {
        float2  _S701 = float2 {p_view_8.x, p_view_8.y};
        float _S702 = p_view_8.z;
        float2  uv0_1 = _S701 / make_float2 (_S702);
        if(_S702 < 0.0f)
        {
            _S700 = true;
        }
        else
        {
            float2  _S703 = make_float2 (1.0f, 0.0f);
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S704;
            (&_S704)->primal_0 = uv0_1;
            (&_S704)->differential_0 = _S703;
            FixedArray<float, 4>  _S705 = dist_coeffs_19;
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S706 = s_fwd_DistOpenCV_distort_0(&_S704, &_S705);
            float2  _S707 = make_float2 (0.0f, 1.0f);
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S708;
            (&_S708)->primal_0 = uv0_1;
            (&_S708)->differential_0 = _S707;
            FixedArray<float, 4>  _S709 = dist_coeffs_19;
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S710 = s_fwd_DistOpenCV_distort_0(&_S708, &_S709);
            Matrix<float, 2, 2>  _S711 = transpose_1(makeMatrix<float, 2, 2> (_S706.differential_0, _S710.differential_0));
            float _S712 = (F32_min((determinant_0(_S711)), ((F32_min((_S711.rows[int(0)].x), (_S711.rows[int(1)].y))))));
            if(_S712 > 0.25f)
            {
                _S700 = _S712 < 4.0f;
            }
            else
            {
                _S700 = false;
            }
            if(_S700)
            {
                FixedArray<float, 4>  _S713 = dist_coeffs_19;
                float2  _S714 = DistOpenCV_distort_0(uv0_1, &_S713);
                _S700 = (dot_0(uv0_1, _S714)) >= 0.0f;
            }
            else
            {
                _S700 = false;
            }
            _S700 = !_S700;
        }
        if(_S700)
        {
            *uv_17 = uv0_1;
            _S700 = false;
            break;
        }
        float2  uv_18 = _S701 / make_float2 (_S702);
        FixedArray<float, 4>  _S715 = dist_coeffs_19;
        float2  _S716 = DistOpenCV_distort_0(uv_18, &_S715);
        *uv_17 = make_float2 (intrins_12.x * _S716.x + intrins_12.z, intrins_12.y * _S716.y + intrins_12.w);
        _S700 = true;
        break;
    }
    return _S700;
}

inline __device__ bool fisheye_proj_nav_opencv(float3  p_view_9, float4  intrins_13, FixedArray<float, 4>  dist_coeffs_20, float2  * uv_19)
{
    bool _S717;
    for(;;)
    {
        float2  _S718 = float2 {p_view_9.x, p_view_9.y};
        float r_66 = length_0(_S718);
        float _S719 = p_view_9.z;
        float theta_4 = (F32_atan2((r_66), (_S719)));
        bool _S720 = theta_4 < 0.00100000004749745f;
        float k_5;
        if(_S720)
        {
            k_5 = (1.0f - theta_4 * theta_4 / 3.0f) / _S719;
        }
        else
        {
            k_5 = theta_4 / r_66;
        }
        float2  _S721 = _S718 * make_float2 (k_5);
        float2  _S722 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S723;
        (&_S723)->primal_0 = _S721;
        (&_S723)->differential_0 = _S722;
        FixedArray<float, 4>  _S724 = dist_coeffs_20;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S725 = s_fwd_DistOpenCV_distort_0(&_S723, &_S724);
        float2  _S726 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S727;
        (&_S727)->primal_0 = _S721;
        (&_S727)->differential_0 = _S726;
        FixedArray<float, 4>  _S728 = dist_coeffs_20;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S729 = s_fwd_DistOpenCV_distort_0(&_S727, &_S728);
        Matrix<float, 2, 2>  _S730 = transpose_1(makeMatrix<float, 2, 2> (_S725.differential_0, _S729.differential_0));
        float _S731 = (F32_min((determinant_0(_S730)), ((F32_min((_S730.rows[int(0)].x), (_S730.rows[int(1)].y))))));
        if(_S731 > 0.25f)
        {
            _S717 = _S731 < 4.0f;
        }
        else
        {
            _S717 = false;
        }
        if(_S717)
        {
            FixedArray<float, 4>  _S732 = dist_coeffs_20;
            float2  _S733 = DistOpenCV_distort_0(_S721, &_S732);
            _S717 = (dot_0(_S721, _S733)) >= 0.0f;
        }
        else
        {
            _S717 = false;
        }
        if(!_S717)
        {
            *uv_19 = _S721;
            _S717 = false;
            break;
        }
        if(_S720)
        {
            k_5 = (1.0f - theta_4 * theta_4 / 3.0f) / _S719;
        }
        else
        {
            k_5 = theta_4 / r_66;
        }
        float2  _S734 = _S718 * make_float2 (k_5);
        FixedArray<float, 4>  _S735 = dist_coeffs_20;
        float2  _S736 = DistOpenCV_distort_0(_S734, &_S735);
        *uv_19 = make_float2 (intrins_13.x * _S736.x + intrins_13.z, intrins_13.y * _S736.y + intrins_13.w);
        _S717 = true;
        break;
    }
    return _S717;
}

inline __device__ bool equisolid_proj_nav_opencv(float3  p_view_10, float4  intrins_14, FixedArray<float, 4>  dist_coeffs_21, float2  * uv_20)
{
    bool _S737;
    for(;;)
    {
        float2  _S738 = float2 {p_view_10.x, p_view_10.y};
        float r_67 = length_0(_S738);
        float _S739 = p_view_10.z;
        float theta_5 = (F32_atan2((r_67), (_S739)));
        bool _S740 = r_67 < 9.99999997475242708e-07f;
        float k_6;
        if(_S740)
        {
            k_6 = (1.0f - theta_5 * theta_5 / 24.0f) / _S739;
        }
        else
        {
            k_6 = 2.0f * (F32_sin((0.5f * theta_5))) / r_67;
        }
        float2  _S741 = _S738 * make_float2 (k_6);
        float2  _S742 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S743;
        (&_S743)->primal_0 = _S741;
        (&_S743)->differential_0 = _S742;
        FixedArray<float, 4>  _S744 = dist_coeffs_21;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S745 = s_fwd_DistOpenCV_distort_0(&_S743, &_S744);
        float2  _S746 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S747;
        (&_S747)->primal_0 = _S741;
        (&_S747)->differential_0 = _S746;
        FixedArray<float, 4>  _S748 = dist_coeffs_21;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S749 = s_fwd_DistOpenCV_distort_0(&_S747, &_S748);
        Matrix<float, 2, 2>  _S750 = transpose_1(makeMatrix<float, 2, 2> (_S745.differential_0, _S749.differential_0));
        float _S751 = (F32_min((determinant_0(_S750)), ((F32_min((_S750.rows[int(0)].x), (_S750.rows[int(1)].y))))));
        if(_S751 > 0.25f)
        {
            _S737 = _S751 < 4.0f;
        }
        else
        {
            _S737 = false;
        }
        if(_S737)
        {
            FixedArray<float, 4>  _S752 = dist_coeffs_21;
            float2  _S753 = DistOpenCV_distort_0(_S741, &_S752);
            _S737 = (dot_0(_S741, _S753)) >= 0.0f;
        }
        else
        {
            _S737 = false;
        }
        if(!_S737)
        {
            *uv_20 = _S741;
            _S737 = false;
            break;
        }
        if(_S740)
        {
            k_6 = (1.0f - theta_5 * theta_5 / 24.0f) / _S739;
        }
        else
        {
            k_6 = 2.0f * (F32_sin((0.5f * theta_5))) / r_67;
        }
        float2  _S754 = _S738 * make_float2 (k_6);
        FixedArray<float, 4>  _S755 = dist_coeffs_21;
        float2  _S756 = DistOpenCV_distort_0(_S754, &_S755);
        *uv_20 = make_float2 (intrins_14.x * _S756.x + intrins_14.z, intrins_14.y * _S756.y + intrins_14.w);
        _S737 = true;
        break;
    }
    return _S737;
}

inline __device__ Matrix<float, 2, 3>  persp_proj_jac_opencv(float3  p_view_11, float4  intrins_15, FixedArray<float, 4>  dist_coeffs_22)
{
    float2  _S757 = float2 {p_view_11.x, p_view_11.y};
    float _S758 = p_view_11.z;
    float2  _S759 = _S757 * make_float2 (0.0f);
    float _S760 = _S758 * _S758;
    float2  s_diff_uv_3 = (make_float2 (1.0f, 0.0f) * make_float2 (_S758) - _S759) / make_float2 (_S760);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S761;
    (&_S761)->primal_0 = _S757 / make_float2 (_S758);
    (&_S761)->differential_0 = s_diff_uv_3;
    FixedArray<float, 4>  _S762 = dist_coeffs_22;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S763 = s_fwd_DistOpenCV_distort_0(&_S761, &_S762);
    float fx_4 = intrins_15.x;
    float fy_4 = intrins_15.y;
    float _S764 = _S763.differential_0.y * fy_4;
    Matrix<float, 2, 3>  J_4;
    *&(((&J_4)->rows + (int(0)))->x) = _S763.differential_0.x * fx_4;
    *&(((&J_4)->rows + (int(1)))->x) = _S764;
    float2  s_diff_uv_4 = (make_float2 (0.0f, 1.0f) * make_float2 (_S758) - _S759) / make_float2 (_S760);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S765;
    (&_S765)->primal_0 = _S757 / make_float2 (_S758);
    (&_S765)->differential_0 = s_diff_uv_4;
    FixedArray<float, 4>  _S766 = dist_coeffs_22;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S767 = s_fwd_DistOpenCV_distort_0(&_S765, &_S766);
    float _S768 = _S767.differential_0.y * fy_4;
    *&(((&J_4)->rows + (int(0)))->y) = _S767.differential_0.x * fx_4;
    *&(((&J_4)->rows + (int(1)))->y) = _S768;
    float2  s_diff_uv_5 = (make_float2 (0.0f, 0.0f) * make_float2 (_S758) - _S757) / make_float2 (_S760);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S769;
    (&_S769)->primal_0 = _S757 / make_float2 (_S758);
    (&_S769)->differential_0 = s_diff_uv_5;
    FixedArray<float, 4>  _S770 = dist_coeffs_22;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S771 = s_fwd_DistOpenCV_distort_0(&_S769, &_S770);
    float _S772 = _S771.differential_0.y * fy_4;
    *&(((&J_4)->rows + (int(0)))->z) = _S771.differential_0.x * fx_4;
    *&(((&J_4)->rows + (int(1)))->z) = _S772;
    return J_4;
}

inline __device__ Matrix<float, 2, 3>  fisheye_proj_jac_opencv(float3  p_view_12, float4  intrins_16, FixedArray<float, 4>  dist_coeffs_23)
{
    Matrix<float, 2, 3>  J_5;
    float2  _S773 = float2 {p_view_12.x, p_view_12.y};
    float2  _S774 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S775;
    (&_S775)->primal_0 = _S773;
    (&_S775)->differential_0 = _S774;
    DiffPair_float_0 _S776 = s_fwd_length_impl_0(&_S775);
    float _S777 = p_view_12.z;
    DiffPair_float_0 _S778;
    (&_S778)->primal_0 = _S776.primal_0;
    (&_S778)->differential_0 = _S776.differential_0;
    DiffPair_float_0 _S779;
    (&_S779)->primal_0 = _S777;
    (&_S779)->differential_0 = 0.0f;
    DiffPair_float_0 _S780 = _d_atan2_0(&_S778, &_S779);
    float k_7;
    float s_diff_k_2;
    if((_S780.primal_0) < 0.00100000004749745f)
    {
        float _S781 = _S780.differential_0 * _S780.primal_0;
        float _S782 = 1.0f - _S780.primal_0 * _S780.primal_0 / 3.0f;
        float _S783 = ((0.0f - (_S781 + _S781) * 0.3333333432674408f) * _S777 - _S782 * 0.0f) / (_S777 * _S777);
        k_7 = _S782 / _S777;
        s_diff_k_2 = _S783;
    }
    else
    {
        float _S784 = (_S780.differential_0 * _S776.primal_0 - _S780.primal_0 * _S776.differential_0) / (_S776.primal_0 * _S776.primal_0);
        k_7 = _S780.primal_0 / _S776.primal_0;
        s_diff_k_2 = _S784;
    }
    float2  _S785 = _S773 * make_float2 (k_7);
    float2  _S786 = _S774 * make_float2 (k_7) + make_float2 (s_diff_k_2) * _S773;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S787;
    (&_S787)->primal_0 = _S785;
    (&_S787)->differential_0 = _S786;
    FixedArray<float, 4>  _S788 = dist_coeffs_23;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S789 = s_fwd_DistOpenCV_distort_0(&_S787, &_S788);
    float fx_5 = intrins_16.x;
    float fy_5 = intrins_16.y;
    float _S790 = _S789.differential_0.y * fy_5;
    *&(((&J_5)->rows + (int(0)))->x) = _S789.differential_0.x * fx_5;
    *&(((&J_5)->rows + (int(1)))->x) = _S790;
    float2  _S791 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S792;
    (&_S792)->primal_0 = _S773;
    (&_S792)->differential_0 = _S791;
    DiffPair_float_0 _S793 = s_fwd_length_impl_0(&_S792);
    DiffPair_float_0 _S794;
    (&_S794)->primal_0 = _S793.primal_0;
    (&_S794)->differential_0 = _S793.differential_0;
    DiffPair_float_0 _S795;
    (&_S795)->primal_0 = _S777;
    (&_S795)->differential_0 = 0.0f;
    DiffPair_float_0 _S796 = _d_atan2_0(&_S794, &_S795);
    if((_S796.primal_0) < 0.00100000004749745f)
    {
        float _S797 = _S796.differential_0 * _S796.primal_0;
        float _S798 = 1.0f - _S796.primal_0 * _S796.primal_0 / 3.0f;
        float _S799 = ((0.0f - (_S797 + _S797) * 0.3333333432674408f) * _S777 - _S798 * 0.0f) / (_S777 * _S777);
        k_7 = _S798 / _S777;
        s_diff_k_2 = _S799;
    }
    else
    {
        float _S800 = (_S796.differential_0 * _S793.primal_0 - _S796.primal_0 * _S793.differential_0) / (_S793.primal_0 * _S793.primal_0);
        k_7 = _S796.primal_0 / _S793.primal_0;
        s_diff_k_2 = _S800;
    }
    float2  _S801 = _S773 * make_float2 (k_7);
    float2  _S802 = _S791 * make_float2 (k_7) + make_float2 (s_diff_k_2) * _S773;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S803;
    (&_S803)->primal_0 = _S801;
    (&_S803)->differential_0 = _S802;
    FixedArray<float, 4>  _S804 = dist_coeffs_23;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S805 = s_fwd_DistOpenCV_distort_0(&_S803, &_S804);
    float _S806 = _S805.differential_0.y * fy_5;
    *&(((&J_5)->rows + (int(0)))->y) = _S805.differential_0.x * fx_5;
    *&(((&J_5)->rows + (int(1)))->y) = _S806;
    float2  _S807 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S808;
    (&_S808)->primal_0 = _S773;
    (&_S808)->differential_0 = _S807;
    DiffPair_float_0 _S809 = s_fwd_length_impl_0(&_S808);
    DiffPair_float_0 _S810;
    (&_S810)->primal_0 = _S809.primal_0;
    (&_S810)->differential_0 = _S809.differential_0;
    DiffPair_float_0 _S811;
    (&_S811)->primal_0 = _S777;
    (&_S811)->differential_0 = 1.0f;
    DiffPair_float_0 _S812 = _d_atan2_0(&_S810, &_S811);
    if((_S812.primal_0) < 0.00100000004749745f)
    {
        float _S813 = _S812.differential_0 * _S812.primal_0;
        float _S814 = 1.0f - _S812.primal_0 * _S812.primal_0 / 3.0f;
        float _S815 = ((0.0f - (_S813 + _S813) * 0.3333333432674408f) * _S777 - _S814) / (_S777 * _S777);
        k_7 = _S814 / _S777;
        s_diff_k_2 = _S815;
    }
    else
    {
        float _S816 = (_S812.differential_0 * _S809.primal_0 - _S812.primal_0 * _S809.differential_0) / (_S809.primal_0 * _S809.primal_0);
        k_7 = _S812.primal_0 / _S809.primal_0;
        s_diff_k_2 = _S816;
    }
    float2  _S817 = _S773 * make_float2 (k_7);
    float2  _S818 = _S807 * make_float2 (k_7) + make_float2 (s_diff_k_2) * _S773;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S819;
    (&_S819)->primal_0 = _S817;
    (&_S819)->differential_0 = _S818;
    FixedArray<float, 4>  _S820 = dist_coeffs_23;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S821 = s_fwd_DistOpenCV_distort_0(&_S819, &_S820);
    float _S822 = _S821.differential_0.y * fy_5;
    *&(((&J_5)->rows + (int(0)))->z) = _S821.differential_0.x * fx_5;
    *&(((&J_5)->rows + (int(1)))->z) = _S822;
    return J_5;
}

inline __device__ Matrix<float, 2, 3>  equisolid_proj_jac_opencv(float3  p_view_13, float4  intrins_17, FixedArray<float, 4>  dist_coeffs_24)
{
    Matrix<float, 2, 3>  J_6;
    float2  _S823 = float2 {p_view_13.x, p_view_13.y};
    float2  _S824 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S825;
    (&_S825)->primal_0 = _S823;
    (&_S825)->differential_0 = _S824;
    DiffPair_float_0 _S826 = s_fwd_length_impl_0(&_S825);
    float _S827 = p_view_13.z;
    DiffPair_float_0 _S828;
    (&_S828)->primal_0 = _S826.primal_0;
    (&_S828)->differential_0 = _S826.differential_0;
    DiffPair_float_0 _S829;
    (&_S829)->primal_0 = _S827;
    (&_S829)->differential_0 = 0.0f;
    DiffPair_float_0 _S830 = _d_atan2_0(&_S828, &_S829);
    float k_8;
    float s_diff_k_3;
    if((_S826.primal_0) < 9.99999997475242708e-07f)
    {
        float _S831 = _S830.differential_0 * _S830.primal_0;
        float _S832 = 1.0f - _S830.primal_0 * _S830.primal_0 / 24.0f;
        float _S833 = ((0.0f - (_S831 + _S831) * 0.0416666679084301f) * _S827 - _S832 * 0.0f) / (_S827 * _S827);
        k_8 = _S832 / _S827;
        s_diff_k_3 = _S833;
    }
    else
    {
        float _S834 = _S830.differential_0 * 0.5f;
        DiffPair_float_0 _S835;
        (&_S835)->primal_0 = 0.5f * _S830.primal_0;
        (&_S835)->differential_0 = _S834;
        DiffPair_float_0 _S836 = _d_sin_0(&_S835);
        float _S837 = 2.0f * _S836.primal_0;
        float _S838 = (_S836.differential_0 * 2.0f * _S826.primal_0 - _S837 * _S826.differential_0) / (_S826.primal_0 * _S826.primal_0);
        k_8 = _S837 / _S826.primal_0;
        s_diff_k_3 = _S838;
    }
    float2  _S839 = _S823 * make_float2 (k_8);
    float2  _S840 = _S824 * make_float2 (k_8) + make_float2 (s_diff_k_3) * _S823;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S841;
    (&_S841)->primal_0 = _S839;
    (&_S841)->differential_0 = _S840;
    FixedArray<float, 4>  _S842 = dist_coeffs_24;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S843 = s_fwd_DistOpenCV_distort_0(&_S841, &_S842);
    float fx_6 = intrins_17.x;
    float fy_6 = intrins_17.y;
    float _S844 = _S843.differential_0.y * fy_6;
    *&(((&J_6)->rows + (int(0)))->x) = _S843.differential_0.x * fx_6;
    *&(((&J_6)->rows + (int(1)))->x) = _S844;
    float2  _S845 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S846;
    (&_S846)->primal_0 = _S823;
    (&_S846)->differential_0 = _S845;
    DiffPair_float_0 _S847 = s_fwd_length_impl_0(&_S846);
    DiffPair_float_0 _S848;
    (&_S848)->primal_0 = _S847.primal_0;
    (&_S848)->differential_0 = _S847.differential_0;
    DiffPair_float_0 _S849;
    (&_S849)->primal_0 = _S827;
    (&_S849)->differential_0 = 0.0f;
    DiffPair_float_0 _S850 = _d_atan2_0(&_S848, &_S849);
    if((_S847.primal_0) < 9.99999997475242708e-07f)
    {
        float _S851 = _S850.differential_0 * _S850.primal_0;
        float _S852 = 1.0f - _S850.primal_0 * _S850.primal_0 / 24.0f;
        float _S853 = ((0.0f - (_S851 + _S851) * 0.0416666679084301f) * _S827 - _S852 * 0.0f) / (_S827 * _S827);
        k_8 = _S852 / _S827;
        s_diff_k_3 = _S853;
    }
    else
    {
        float _S854 = _S850.differential_0 * 0.5f;
        DiffPair_float_0 _S855;
        (&_S855)->primal_0 = 0.5f * _S850.primal_0;
        (&_S855)->differential_0 = _S854;
        DiffPair_float_0 _S856 = _d_sin_0(&_S855);
        float _S857 = 2.0f * _S856.primal_0;
        float _S858 = (_S856.differential_0 * 2.0f * _S847.primal_0 - _S857 * _S847.differential_0) / (_S847.primal_0 * _S847.primal_0);
        k_8 = _S857 / _S847.primal_0;
        s_diff_k_3 = _S858;
    }
    float2  _S859 = _S823 * make_float2 (k_8);
    float2  _S860 = _S845 * make_float2 (k_8) + make_float2 (s_diff_k_3) * _S823;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S861;
    (&_S861)->primal_0 = _S859;
    (&_S861)->differential_0 = _S860;
    FixedArray<float, 4>  _S862 = dist_coeffs_24;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S863 = s_fwd_DistOpenCV_distort_0(&_S861, &_S862);
    float _S864 = _S863.differential_0.y * fy_6;
    *&(((&J_6)->rows + (int(0)))->y) = _S863.differential_0.x * fx_6;
    *&(((&J_6)->rows + (int(1)))->y) = _S864;
    float2  _S865 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S866;
    (&_S866)->primal_0 = _S823;
    (&_S866)->differential_0 = _S865;
    DiffPair_float_0 _S867 = s_fwd_length_impl_0(&_S866);
    DiffPair_float_0 _S868;
    (&_S868)->primal_0 = _S867.primal_0;
    (&_S868)->differential_0 = _S867.differential_0;
    DiffPair_float_0 _S869;
    (&_S869)->primal_0 = _S827;
    (&_S869)->differential_0 = 1.0f;
    DiffPair_float_0 _S870 = _d_atan2_0(&_S868, &_S869);
    if((_S867.primal_0) < 9.99999997475242708e-07f)
    {
        float _S871 = _S870.differential_0 * _S870.primal_0;
        float _S872 = 1.0f - _S870.primal_0 * _S870.primal_0 / 24.0f;
        float _S873 = ((0.0f - (_S871 + _S871) * 0.0416666679084301f) * _S827 - _S872) / (_S827 * _S827);
        k_8 = _S872 / _S827;
        s_diff_k_3 = _S873;
    }
    else
    {
        float _S874 = _S870.differential_0 * 0.5f;
        DiffPair_float_0 _S875;
        (&_S875)->primal_0 = 0.5f * _S870.primal_0;
        (&_S875)->differential_0 = _S874;
        DiffPair_float_0 _S876 = _d_sin_0(&_S875);
        float _S877 = 2.0f * _S876.primal_0;
        float _S878 = (_S876.differential_0 * 2.0f * _S867.primal_0 - _S877 * _S867.differential_0) / (_S867.primal_0 * _S867.primal_0);
        k_8 = _S877 / _S867.primal_0;
        s_diff_k_3 = _S878;
    }
    float2  _S879 = _S823 * make_float2 (k_8);
    float2  _S880 = _S865 * make_float2 (k_8) + make_float2 (s_diff_k_3) * _S823;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S881;
    (&_S881)->primal_0 = _S879;
    (&_S881)->differential_0 = _S880;
    FixedArray<float, 4>  _S882 = dist_coeffs_24;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S883 = s_fwd_DistOpenCV_distort_0(&_S881, &_S882);
    float _S884 = _S883.differential_0.y * fy_6;
    *&(((&J_6)->rows + (int(0)))->z) = _S883.differential_0.x * fx_6;
    *&(((&J_6)->rows + (int(1)))->z) = _S884;
    return J_6;
}

inline __device__ float2  distort_point_opencv(float2  uv_21, int camera_model_8, FixedArray<float, 4>  dist_coeffs_25)
{
    float2  _S885;
    for(;;)
    {
        if(camera_model_8 == int(3))
        {
            _S885 = uv_21;
            break;
        }
        float k_9;
        if(camera_model_8 == int(1))
        {
            float r_68 = length_0(uv_21);
            float theta_6 = (F32_atan((r_68)));
            if(r_68 < 0.00100000004749745f)
            {
                k_9 = 1.0f - theta_6 * theta_6 / 6.0f;
            }
            else
            {
                k_9 = theta_6 / r_68;
            }
            _S885 = uv_21 * make_float2 (k_9);
        }
        else
        {
            if(camera_model_8 == int(2))
            {
                float r_69 = length_0(uv_21);
                float theta_7 = (F32_atan((r_69)));
                if(r_69 < 0.00100000004749745f)
                {
                    k_9 = 1.0f - theta_7 * theta_7 / 24.0f;
                }
                else
                {
                    k_9 = 2.0f * (F32_sin((0.5f * theta_7))) / r_69;
                }
                _S885 = uv_21 * make_float2 (k_9);
            }
            else
            {
                _S885 = uv_21;
            }
        }
        FixedArray<float, 4>  _S886 = dist_coeffs_25;
        float2  _S887 = DistOpenCV_distort_0(_S885, &_S886);
        _S885 = _S887;
        break;
    }
    return _S885;
}

inline __device__ bool undistort_point_opencv(float2  uv_22, int camera_model_9, FixedArray<float, 4>  dist_coeffs_26, float2  * uv_undist_4)
{
    bool _S888;
    for(;;)
    {
        *uv_undist_4 = make_float2 (0.0f);
        if(camera_model_9 == int(3))
        {
            float lon_2 = uv_22.x;
            float lat_27 = uv_22.y;
            float cl_27 = (F32_cos((lat_27)));
            *uv_undist_4 = make_float2 (cl_27 * (F32_sin((lon_2))), (F32_sin((lat_27)))) / make_float2 ((F32_max((cl_27 * (F32_cos((lon_2)))), (9.999999960041972e-13f))));
            _S888 = true;
            break;
        }
        FixedArray<float, 4>  _S889 = dist_coeffs_26;
        float2  uv_u_27;
        bool _S890 = undistort_point_1(uv_22, &_S889, int(8), &uv_u_27);
        if(!_S890)
        {
            _S888 = false;
            break;
        }
        float2  _S891 = uv_u_27;
        float3  raydir_3;
        if(camera_model_9 == int(1))
        {
            float r_70 = length_0(_S891);
            float s_6;
            if(r_70 < 0.00100000004749745f)
            {
                s_6 = 1.0f - r_70 * r_70 / 6.0f;
            }
            else
            {
                s_6 = (F32_sin((r_70))) / r_70;
            }
            raydir_3 = make_float3 ((_S891 * make_float2 (s_6)).x, (_S891 * make_float2 (s_6)).y, (F32_cos((r_70))));
        }
        else
        {
            if(camera_model_9 == int(2))
            {
                float r_71 = length_0(_S891);
                raydir_3 = make_float3 ((_S891 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_71 * r_71)))))))).x, (_S891 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_71 * r_71)))))))).y, 1.0f - 0.5f * r_71 * r_71);
            }
            else
            {
                raydir_3 = make_float3 (_S891.x, _S891.y, 1.0f);
            }
        }
        *uv_undist_4 = float2 {raydir_3.x, raydir_3.y} / make_float2 ((F32_max((raydir_3.z), (9.999999960041972e-13f))));
        _S888 = true;
        break;
    }
    return _S888;
}

inline __device__ bool unproject_point_opencv(float2  uv_23, int camera_model_10, FixedArray<float, 4>  dist_coeffs_27, float3  * raydir_4)
{
    bool _S892;
    for(;;)
    {
        if(camera_model_10 == int(4))
        {
            *raydir_4 = make_float3 (0.0f, 0.0f, 1.0f);
            _S892 = true;
            break;
        }
        int3  _S893 = make_int3 (int(0));
        float3  _S894 = make_float3 ((float)_S893.x, (float)_S893.y, (float)_S893.z);
        *raydir_4 = _S894;
        if(camera_model_10 == int(3))
        {
            float lon_3 = uv_23.x;
            float lat_28 = uv_23.y;
            float cl_28 = (F32_cos((lat_28)));
            *raydir_4 = make_float3 (cl_28 * (F32_sin((lon_3))), (F32_sin((lat_28))), cl_28 * (F32_cos((lon_3))));
            _S892 = true;
            break;
        }
        FixedArray<float, 4>  _S895 = dist_coeffs_27;
        float2  uv_u_28;
        bool _S896 = undistort_point_1(uv_23, &_S895, int(8), &uv_u_28);
        if(!_S896)
        {
            _S892 = false;
            break;
        }
        float2  _S897 = uv_u_28;
        if(camera_model_10 == int(1))
        {
            float r_72 = length_0(_S897);
            float s_7;
            if(r_72 < 0.00100000004749745f)
            {
                s_7 = 1.0f - r_72 * r_72 / 6.0f;
            }
            else
            {
                s_7 = (F32_sin((r_72))) / r_72;
            }
            *raydir_4 = make_float3 ((_S897 * make_float2 (s_7)).x, (_S897 * make_float2 (s_7)).y, (F32_cos((r_72))));
        }
        else
        {
            if(camera_model_10 == int(2))
            {
                float r_73 = length_0(_S897);
                *raydir_4 = make_float3 ((_S897 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_73 * r_73)))))))).x, (_S897 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_73 * r_73)))))))).y, 1.0f - 0.5f * r_73 * r_73);
            }
            else
            {
                *raydir_4 = make_float3 (_S897.x, _S897.y, 1.0f);
            }
        }
        _S892 = true;
        break;
    }
    return _S892;
}

inline __device__ bool generate_ray_opencv(float2  uv_24, int camera_model_11, FixedArray<float, 4>  dist_coeffs_28, float3  * raydir_5)
{
    bool _S898;
    for(;;)
    {
        if(camera_model_11 == int(4))
        {
            *raydir_5 = make_float3 (0.0f, 0.0f, 1.0f);
            _S898 = true;
            break;
        }
        if(camera_model_11 == int(3))
        {
            float _S899 = uv_24.x;
            if((F32_abs((_S899))) > 3.14159274101257324f)
            {
                _S898 = true;
            }
            else
            {
                _S898 = (F32_abs((uv_24.y))) > 1.57079637050628662f;
            }
            if(_S898)
            {
                int3  _S900 = make_int3 (int(0));
                float3  _S901 = make_float3 ((float)_S900.x, (float)_S900.y, (float)_S900.z);
                *raydir_5 = _S901;
                _S898 = false;
                break;
            }
            float lat_29 = uv_24.y;
            float cl_29 = (F32_cos((lat_29)));
            *raydir_5 = make_float3 (cl_29 * (F32_sin((_S899))), (F32_sin((lat_29))), cl_29 * (F32_cos((_S899))));
            _S898 = true;
            break;
        }
        FixedArray<float, 4>  _S902 = dist_coeffs_28;
        float2  uv_u_29;
        bool _S903 = undistort_point_1(uv_24, &_S902, int(8), &uv_u_29);
        if(!_S903)
        {
            int3  _S904 = make_int3 (int(0));
            float3  _S905 = make_float3 ((float)_S904.x, (float)_S904.y, (float)_S904.z);
            *raydir_5 = _S905;
            _S898 = false;
            break;
        }
        float2  _S906 = uv_u_29;
        if(camera_model_11 == int(1))
        {
            float r_74 = length_0(_S906);
            if(r_74 >= 3.14159274101257324f)
            {
                int3  _S907 = make_int3 (int(0));
                float3  _S908 = make_float3 ((float)_S907.x, (float)_S907.y, (float)_S907.z);
                *raydir_5 = _S908;
                _S898 = false;
                break;
            }
            float s_8;
            if(r_74 < 0.00100000004749745f)
            {
                s_8 = 1.0f - r_74 * r_74 / 6.0f;
            }
            else
            {
                s_8 = (F32_sin((r_74))) / r_74;
            }
            *raydir_5 = make_float3 ((_S906 * make_float2 (s_8)).x, (_S906 * make_float2 (s_8)).y, (F32_cos((r_74))));
        }
        else
        {
            if(camera_model_11 == int(2))
            {
                float r_75 = length_0(_S906);
                if(r_75 >= 2.0f)
                {
                    int3  _S909 = make_int3 (int(0));
                    float3  _S910 = make_float3 ((float)_S909.x, (float)_S909.y, (float)_S909.z);
                    *raydir_5 = _S910;
                    _S898 = false;
                    break;
                }
                *raydir_5 = make_float3 ((_S906 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_75 * r_75)))))))).x, (_S906 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_75 * r_75)))))))).y, 1.0f - 0.5f * r_75 * r_75);
            }
            else
            {
                *raydir_5 = make_float3 (_S906.x, _S906.y, 1.0f);
            }
        }
        *raydir_5 = normalize_0(*raydir_5);
        _S898 = true;
        break;
    }
    return _S898;
}

inline __device__ bool pixel_rect_quad_opencv(int camera_model_12, float4  intrins_18, FixedArray<float, 4>  dist_coeffs_29, float2  lo_4, float2  hi_4, float3  * q0_4, float3  * q1_4, float3  * q2_4, float3  * q3_4)
{
    FixedArray<float, 4>  _S911 = dist_coeffs_29;
    bool _S912 = pixel_rect_quad_1(camera_model_12, intrins_18, &_S911, lo_4, hi_4, q0_4, q1_4, q2_4, q3_4);
    return _S912;
}

inline __device__ bool is_valid_distortion_prism(float2  uv_25, FixedArray<float, 8>  dist_coeffs_30)
{
    float2  _S913 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S914;
    (&_S914)->primal_0 = uv_25;
    (&_S914)->differential_0 = _S913;
    FixedArray<float, 8>  _S915 = dist_coeffs_30;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S916 = s_fwd_DistThinPrism_distort_0(&_S914, &_S915);
    float2  _S917 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S918;
    (&_S918)->primal_0 = uv_25;
    (&_S918)->differential_0 = _S917;
    FixedArray<float, 8>  _S919 = dist_coeffs_30;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S920 = s_fwd_DistThinPrism_distort_0(&_S918, &_S919);
    Matrix<float, 2, 2>  _S921 = transpose_1(makeMatrix<float, 2, 2> (_S916.differential_0, _S920.differential_0));
    float _S922 = (F32_min((determinant_0(_S921)), ((F32_min((_S921.rows[int(0)].x), (_S921.rows[int(1)].y))))));
    bool _S923;
    if(_S922 > 0.25f)
    {
        _S923 = _S922 < 4.0f;
    }
    else
    {
        _S923 = false;
    }
    if(_S923)
    {
        FixedArray<float, 8>  _S924 = dist_coeffs_30;
        float2  _S925 = DistThinPrism_distort_0(uv_25, &_S924);
        _S923 = (dot_0(uv_25, _S925)) >= 0.0f;
    }
    else
    {
        _S923 = false;
    }
    return _S923;
}

inline __device__ bool persp_proj_nav_prism(float3  p_view_14, float4  intrins_19, FixedArray<float, 8>  dist_coeffs_31, float2  * uv_26)
{
    bool _S926;
    for(;;)
    {
        float2  _S927 = float2 {p_view_14.x, p_view_14.y};
        float _S928 = p_view_14.z;
        float2  uv0_2 = _S927 / make_float2 (_S928);
        if(_S928 < 0.0f)
        {
            _S926 = true;
        }
        else
        {
            float2  _S929 = make_float2 (1.0f, 0.0f);
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S930;
            (&_S930)->primal_0 = uv0_2;
            (&_S930)->differential_0 = _S929;
            FixedArray<float, 8>  _S931 = dist_coeffs_31;
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S932 = s_fwd_DistThinPrism_distort_0(&_S930, &_S931);
            float2  _S933 = make_float2 (0.0f, 1.0f);
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S934;
            (&_S934)->primal_0 = uv0_2;
            (&_S934)->differential_0 = _S933;
            FixedArray<float, 8>  _S935 = dist_coeffs_31;
            DiffPair_vectorx3Cfloatx2C2x3E_0 _S936 = s_fwd_DistThinPrism_distort_0(&_S934, &_S935);
            Matrix<float, 2, 2>  _S937 = transpose_1(makeMatrix<float, 2, 2> (_S932.differential_0, _S936.differential_0));
            float _S938 = (F32_min((determinant_0(_S937)), ((F32_min((_S937.rows[int(0)].x), (_S937.rows[int(1)].y))))));
            if(_S938 > 0.25f)
            {
                _S926 = _S938 < 4.0f;
            }
            else
            {
                _S926 = false;
            }
            if(_S926)
            {
                FixedArray<float, 8>  _S939 = dist_coeffs_31;
                float2  _S940 = DistThinPrism_distort_0(uv0_2, &_S939);
                _S926 = (dot_0(uv0_2, _S940)) >= 0.0f;
            }
            else
            {
                _S926 = false;
            }
            _S926 = !_S926;
        }
        if(_S926)
        {
            *uv_26 = uv0_2;
            _S926 = false;
            break;
        }
        float2  uv_27 = _S927 / make_float2 (_S928);
        FixedArray<float, 8>  _S941 = dist_coeffs_31;
        float2  _S942 = DistThinPrism_distort_0(uv_27, &_S941);
        *uv_26 = make_float2 (intrins_19.x * _S942.x + intrins_19.z, intrins_19.y * _S942.y + intrins_19.w);
        _S926 = true;
        break;
    }
    return _S926;
}

inline __device__ bool fisheye_proj_nav_prism(float3  p_view_15, float4  intrins_20, FixedArray<float, 8>  dist_coeffs_32, float2  * uv_28)
{
    bool _S943;
    for(;;)
    {
        float2  _S944 = float2 {p_view_15.x, p_view_15.y};
        float r_76 = length_0(_S944);
        float _S945 = p_view_15.z;
        float theta_8 = (F32_atan2((r_76), (_S945)));
        bool _S946 = theta_8 < 0.00100000004749745f;
        float k_10;
        if(_S946)
        {
            k_10 = (1.0f - theta_8 * theta_8 / 3.0f) / _S945;
        }
        else
        {
            k_10 = theta_8 / r_76;
        }
        float2  _S947 = _S944 * make_float2 (k_10);
        float2  _S948 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S949;
        (&_S949)->primal_0 = _S947;
        (&_S949)->differential_0 = _S948;
        FixedArray<float, 8>  _S950 = dist_coeffs_32;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S951 = s_fwd_DistThinPrism_distort_0(&_S949, &_S950);
        float2  _S952 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S953;
        (&_S953)->primal_0 = _S947;
        (&_S953)->differential_0 = _S952;
        FixedArray<float, 8>  _S954 = dist_coeffs_32;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S955 = s_fwd_DistThinPrism_distort_0(&_S953, &_S954);
        Matrix<float, 2, 2>  _S956 = transpose_1(makeMatrix<float, 2, 2> (_S951.differential_0, _S955.differential_0));
        float _S957 = (F32_min((determinant_0(_S956)), ((F32_min((_S956.rows[int(0)].x), (_S956.rows[int(1)].y))))));
        if(_S957 > 0.25f)
        {
            _S943 = _S957 < 4.0f;
        }
        else
        {
            _S943 = false;
        }
        if(_S943)
        {
            FixedArray<float, 8>  _S958 = dist_coeffs_32;
            float2  _S959 = DistThinPrism_distort_0(_S947, &_S958);
            _S943 = (dot_0(_S947, _S959)) >= 0.0f;
        }
        else
        {
            _S943 = false;
        }
        if(!_S943)
        {
            *uv_28 = _S947;
            _S943 = false;
            break;
        }
        if(_S946)
        {
            k_10 = (1.0f - theta_8 * theta_8 / 3.0f) / _S945;
        }
        else
        {
            k_10 = theta_8 / r_76;
        }
        float2  _S960 = _S944 * make_float2 (k_10);
        FixedArray<float, 8>  _S961 = dist_coeffs_32;
        float2  _S962 = DistThinPrism_distort_0(_S960, &_S961);
        *uv_28 = make_float2 (intrins_20.x * _S962.x + intrins_20.z, intrins_20.y * _S962.y + intrins_20.w);
        _S943 = true;
        break;
    }
    return _S943;
}

inline __device__ bool equisolid_proj_nav_prism(float3  p_view_16, float4  intrins_21, FixedArray<float, 8>  dist_coeffs_33, float2  * uv_29)
{
    bool _S963;
    for(;;)
    {
        float2  _S964 = float2 {p_view_16.x, p_view_16.y};
        float r_77 = length_0(_S964);
        float _S965 = p_view_16.z;
        float theta_9 = (F32_atan2((r_77), (_S965)));
        bool _S966 = r_77 < 9.99999997475242708e-07f;
        float k_11;
        if(_S966)
        {
            k_11 = (1.0f - theta_9 * theta_9 / 24.0f) / _S965;
        }
        else
        {
            k_11 = 2.0f * (F32_sin((0.5f * theta_9))) / r_77;
        }
        float2  _S967 = _S964 * make_float2 (k_11);
        float2  _S968 = make_float2 (1.0f, 0.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S969;
        (&_S969)->primal_0 = _S967;
        (&_S969)->differential_0 = _S968;
        FixedArray<float, 8>  _S970 = dist_coeffs_33;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S971 = s_fwd_DistThinPrism_distort_0(&_S969, &_S970);
        float2  _S972 = make_float2 (0.0f, 1.0f);
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S973;
        (&_S973)->primal_0 = _S967;
        (&_S973)->differential_0 = _S972;
        FixedArray<float, 8>  _S974 = dist_coeffs_33;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S975 = s_fwd_DistThinPrism_distort_0(&_S973, &_S974);
        Matrix<float, 2, 2>  _S976 = transpose_1(makeMatrix<float, 2, 2> (_S971.differential_0, _S975.differential_0));
        float _S977 = (F32_min((determinant_0(_S976)), ((F32_min((_S976.rows[int(0)].x), (_S976.rows[int(1)].y))))));
        if(_S977 > 0.25f)
        {
            _S963 = _S977 < 4.0f;
        }
        else
        {
            _S963 = false;
        }
        if(_S963)
        {
            FixedArray<float, 8>  _S978 = dist_coeffs_33;
            float2  _S979 = DistThinPrism_distort_0(_S967, &_S978);
            _S963 = (dot_0(_S967, _S979)) >= 0.0f;
        }
        else
        {
            _S963 = false;
        }
        if(!_S963)
        {
            *uv_29 = _S967;
            _S963 = false;
            break;
        }
        if(_S966)
        {
            k_11 = (1.0f - theta_9 * theta_9 / 24.0f) / _S965;
        }
        else
        {
            k_11 = 2.0f * (F32_sin((0.5f * theta_9))) / r_77;
        }
        float2  _S980 = _S964 * make_float2 (k_11);
        FixedArray<float, 8>  _S981 = dist_coeffs_33;
        float2  _S982 = DistThinPrism_distort_0(_S980, &_S981);
        *uv_29 = make_float2 (intrins_21.x * _S982.x + intrins_21.z, intrins_21.y * _S982.y + intrins_21.w);
        _S963 = true;
        break;
    }
    return _S963;
}

inline __device__ Matrix<float, 2, 3>  persp_proj_jac_prism(float3  p_view_17, float4  intrins_22, FixedArray<float, 8>  dist_coeffs_34)
{
    float2  _S983 = float2 {p_view_17.x, p_view_17.y};
    float _S984 = p_view_17.z;
    float2  _S985 = _S983 * make_float2 (0.0f);
    float _S986 = _S984 * _S984;
    float2  s_diff_uv_6 = (make_float2 (1.0f, 0.0f) * make_float2 (_S984) - _S985) / make_float2 (_S986);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S987;
    (&_S987)->primal_0 = _S983 / make_float2 (_S984);
    (&_S987)->differential_0 = s_diff_uv_6;
    FixedArray<float, 8>  _S988 = dist_coeffs_34;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S989 = s_fwd_DistThinPrism_distort_0(&_S987, &_S988);
    float fx_7 = intrins_22.x;
    float fy_7 = intrins_22.y;
    float _S990 = _S989.differential_0.y * fy_7;
    Matrix<float, 2, 3>  J_7;
    *&(((&J_7)->rows + (int(0)))->x) = _S989.differential_0.x * fx_7;
    *&(((&J_7)->rows + (int(1)))->x) = _S990;
    float2  s_diff_uv_7 = (make_float2 (0.0f, 1.0f) * make_float2 (_S984) - _S985) / make_float2 (_S986);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S991;
    (&_S991)->primal_0 = _S983 / make_float2 (_S984);
    (&_S991)->differential_0 = s_diff_uv_7;
    FixedArray<float, 8>  _S992 = dist_coeffs_34;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S993 = s_fwd_DistThinPrism_distort_0(&_S991, &_S992);
    float _S994 = _S993.differential_0.y * fy_7;
    *&(((&J_7)->rows + (int(0)))->y) = _S993.differential_0.x * fx_7;
    *&(((&J_7)->rows + (int(1)))->y) = _S994;
    float2  s_diff_uv_8 = (make_float2 (0.0f, 0.0f) * make_float2 (_S984) - _S983) / make_float2 (_S986);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S995;
    (&_S995)->primal_0 = _S983 / make_float2 (_S984);
    (&_S995)->differential_0 = s_diff_uv_8;
    FixedArray<float, 8>  _S996 = dist_coeffs_34;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S997 = s_fwd_DistThinPrism_distort_0(&_S995, &_S996);
    float _S998 = _S997.differential_0.y * fy_7;
    *&(((&J_7)->rows + (int(0)))->z) = _S997.differential_0.x * fx_7;
    *&(((&J_7)->rows + (int(1)))->z) = _S998;
    return J_7;
}

inline __device__ Matrix<float, 2, 3>  fisheye_proj_jac_prism(float3  p_view_18, float4  intrins_23, FixedArray<float, 8>  dist_coeffs_35)
{
    Matrix<float, 2, 3>  J_8;
    float2  _S999 = float2 {p_view_18.x, p_view_18.y};
    float2  _S1000 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1001;
    (&_S1001)->primal_0 = _S999;
    (&_S1001)->differential_0 = _S1000;
    DiffPair_float_0 _S1002 = s_fwd_length_impl_0(&_S1001);
    float _S1003 = p_view_18.z;
    DiffPair_float_0 _S1004;
    (&_S1004)->primal_0 = _S1002.primal_0;
    (&_S1004)->differential_0 = _S1002.differential_0;
    DiffPair_float_0 _S1005;
    (&_S1005)->primal_0 = _S1003;
    (&_S1005)->differential_0 = 0.0f;
    DiffPair_float_0 _S1006 = _d_atan2_0(&_S1004, &_S1005);
    float k_12;
    float s_diff_k_4;
    if((_S1006.primal_0) < 0.00100000004749745f)
    {
        float _S1007 = _S1006.differential_0 * _S1006.primal_0;
        float _S1008 = 1.0f - _S1006.primal_0 * _S1006.primal_0 / 3.0f;
        float _S1009 = ((0.0f - (_S1007 + _S1007) * 0.3333333432674408f) * _S1003 - _S1008 * 0.0f) / (_S1003 * _S1003);
        k_12 = _S1008 / _S1003;
        s_diff_k_4 = _S1009;
    }
    else
    {
        float _S1010 = (_S1006.differential_0 * _S1002.primal_0 - _S1006.primal_0 * _S1002.differential_0) / (_S1002.primal_0 * _S1002.primal_0);
        k_12 = _S1006.primal_0 / _S1002.primal_0;
        s_diff_k_4 = _S1010;
    }
    float2  _S1011 = _S999 * make_float2 (k_12);
    float2  _S1012 = _S1000 * make_float2 (k_12) + make_float2 (s_diff_k_4) * _S999;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1013;
    (&_S1013)->primal_0 = _S1011;
    (&_S1013)->differential_0 = _S1012;
    FixedArray<float, 8>  _S1014 = dist_coeffs_35;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1015 = s_fwd_DistThinPrism_distort_0(&_S1013, &_S1014);
    float fx_8 = intrins_23.x;
    float fy_8 = intrins_23.y;
    float _S1016 = _S1015.differential_0.y * fy_8;
    *&(((&J_8)->rows + (int(0)))->x) = _S1015.differential_0.x * fx_8;
    *&(((&J_8)->rows + (int(1)))->x) = _S1016;
    float2  _S1017 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1018;
    (&_S1018)->primal_0 = _S999;
    (&_S1018)->differential_0 = _S1017;
    DiffPair_float_0 _S1019 = s_fwd_length_impl_0(&_S1018);
    DiffPair_float_0 _S1020;
    (&_S1020)->primal_0 = _S1019.primal_0;
    (&_S1020)->differential_0 = _S1019.differential_0;
    DiffPair_float_0 _S1021;
    (&_S1021)->primal_0 = _S1003;
    (&_S1021)->differential_0 = 0.0f;
    DiffPair_float_0 _S1022 = _d_atan2_0(&_S1020, &_S1021);
    if((_S1022.primal_0) < 0.00100000004749745f)
    {
        float _S1023 = _S1022.differential_0 * _S1022.primal_0;
        float _S1024 = 1.0f - _S1022.primal_0 * _S1022.primal_0 / 3.0f;
        float _S1025 = ((0.0f - (_S1023 + _S1023) * 0.3333333432674408f) * _S1003 - _S1024 * 0.0f) / (_S1003 * _S1003);
        k_12 = _S1024 / _S1003;
        s_diff_k_4 = _S1025;
    }
    else
    {
        float _S1026 = (_S1022.differential_0 * _S1019.primal_0 - _S1022.primal_0 * _S1019.differential_0) / (_S1019.primal_0 * _S1019.primal_0);
        k_12 = _S1022.primal_0 / _S1019.primal_0;
        s_diff_k_4 = _S1026;
    }
    float2  _S1027 = _S999 * make_float2 (k_12);
    float2  _S1028 = _S1017 * make_float2 (k_12) + make_float2 (s_diff_k_4) * _S999;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1029;
    (&_S1029)->primal_0 = _S1027;
    (&_S1029)->differential_0 = _S1028;
    FixedArray<float, 8>  _S1030 = dist_coeffs_35;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1031 = s_fwd_DistThinPrism_distort_0(&_S1029, &_S1030);
    float _S1032 = _S1031.differential_0.y * fy_8;
    *&(((&J_8)->rows + (int(0)))->y) = _S1031.differential_0.x * fx_8;
    *&(((&J_8)->rows + (int(1)))->y) = _S1032;
    float2  _S1033 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1034;
    (&_S1034)->primal_0 = _S999;
    (&_S1034)->differential_0 = _S1033;
    DiffPair_float_0 _S1035 = s_fwd_length_impl_0(&_S1034);
    DiffPair_float_0 _S1036;
    (&_S1036)->primal_0 = _S1035.primal_0;
    (&_S1036)->differential_0 = _S1035.differential_0;
    DiffPair_float_0 _S1037;
    (&_S1037)->primal_0 = _S1003;
    (&_S1037)->differential_0 = 1.0f;
    DiffPair_float_0 _S1038 = _d_atan2_0(&_S1036, &_S1037);
    if((_S1038.primal_0) < 0.00100000004749745f)
    {
        float _S1039 = _S1038.differential_0 * _S1038.primal_0;
        float _S1040 = 1.0f - _S1038.primal_0 * _S1038.primal_0 / 3.0f;
        float _S1041 = ((0.0f - (_S1039 + _S1039) * 0.3333333432674408f) * _S1003 - _S1040) / (_S1003 * _S1003);
        k_12 = _S1040 / _S1003;
        s_diff_k_4 = _S1041;
    }
    else
    {
        float _S1042 = (_S1038.differential_0 * _S1035.primal_0 - _S1038.primal_0 * _S1035.differential_0) / (_S1035.primal_0 * _S1035.primal_0);
        k_12 = _S1038.primal_0 / _S1035.primal_0;
        s_diff_k_4 = _S1042;
    }
    float2  _S1043 = _S999 * make_float2 (k_12);
    float2  _S1044 = _S1033 * make_float2 (k_12) + make_float2 (s_diff_k_4) * _S999;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1045;
    (&_S1045)->primal_0 = _S1043;
    (&_S1045)->differential_0 = _S1044;
    FixedArray<float, 8>  _S1046 = dist_coeffs_35;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1047 = s_fwd_DistThinPrism_distort_0(&_S1045, &_S1046);
    float _S1048 = _S1047.differential_0.y * fy_8;
    *&(((&J_8)->rows + (int(0)))->z) = _S1047.differential_0.x * fx_8;
    *&(((&J_8)->rows + (int(1)))->z) = _S1048;
    return J_8;
}

inline __device__ Matrix<float, 2, 3>  equisolid_proj_jac_prism(float3  p_view_19, float4  intrins_24, FixedArray<float, 8>  dist_coeffs_36)
{
    Matrix<float, 2, 3>  J_9;
    float2  _S1049 = float2 {p_view_19.x, p_view_19.y};
    float2  _S1050 = make_float2 (1.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1051;
    (&_S1051)->primal_0 = _S1049;
    (&_S1051)->differential_0 = _S1050;
    DiffPair_float_0 _S1052 = s_fwd_length_impl_0(&_S1051);
    float _S1053 = p_view_19.z;
    DiffPair_float_0 _S1054;
    (&_S1054)->primal_0 = _S1052.primal_0;
    (&_S1054)->differential_0 = _S1052.differential_0;
    DiffPair_float_0 _S1055;
    (&_S1055)->primal_0 = _S1053;
    (&_S1055)->differential_0 = 0.0f;
    DiffPair_float_0 _S1056 = _d_atan2_0(&_S1054, &_S1055);
    float k_13;
    float s_diff_k_5;
    if((_S1052.primal_0) < 9.99999997475242708e-07f)
    {
        float _S1057 = _S1056.differential_0 * _S1056.primal_0;
        float _S1058 = 1.0f - _S1056.primal_0 * _S1056.primal_0 / 24.0f;
        float _S1059 = ((0.0f - (_S1057 + _S1057) * 0.0416666679084301f) * _S1053 - _S1058 * 0.0f) / (_S1053 * _S1053);
        k_13 = _S1058 / _S1053;
        s_diff_k_5 = _S1059;
    }
    else
    {
        float _S1060 = _S1056.differential_0 * 0.5f;
        DiffPair_float_0 _S1061;
        (&_S1061)->primal_0 = 0.5f * _S1056.primal_0;
        (&_S1061)->differential_0 = _S1060;
        DiffPair_float_0 _S1062 = _d_sin_0(&_S1061);
        float _S1063 = 2.0f * _S1062.primal_0;
        float _S1064 = (_S1062.differential_0 * 2.0f * _S1052.primal_0 - _S1063 * _S1052.differential_0) / (_S1052.primal_0 * _S1052.primal_0);
        k_13 = _S1063 / _S1052.primal_0;
        s_diff_k_5 = _S1064;
    }
    float2  _S1065 = _S1049 * make_float2 (k_13);
    float2  _S1066 = _S1050 * make_float2 (k_13) + make_float2 (s_diff_k_5) * _S1049;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1067;
    (&_S1067)->primal_0 = _S1065;
    (&_S1067)->differential_0 = _S1066;
    FixedArray<float, 8>  _S1068 = dist_coeffs_36;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1069 = s_fwd_DistThinPrism_distort_0(&_S1067, &_S1068);
    float fx_9 = intrins_24.x;
    float fy_9 = intrins_24.y;
    float _S1070 = _S1069.differential_0.y * fy_9;
    *&(((&J_9)->rows + (int(0)))->x) = _S1069.differential_0.x * fx_9;
    *&(((&J_9)->rows + (int(1)))->x) = _S1070;
    float2  _S1071 = make_float2 (0.0f, 1.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1072;
    (&_S1072)->primal_0 = _S1049;
    (&_S1072)->differential_0 = _S1071;
    DiffPair_float_0 _S1073 = s_fwd_length_impl_0(&_S1072);
    DiffPair_float_0 _S1074;
    (&_S1074)->primal_0 = _S1073.primal_0;
    (&_S1074)->differential_0 = _S1073.differential_0;
    DiffPair_float_0 _S1075;
    (&_S1075)->primal_0 = _S1053;
    (&_S1075)->differential_0 = 0.0f;
    DiffPair_float_0 _S1076 = _d_atan2_0(&_S1074, &_S1075);
    if((_S1073.primal_0) < 9.99999997475242708e-07f)
    {
        float _S1077 = _S1076.differential_0 * _S1076.primal_0;
        float _S1078 = 1.0f - _S1076.primal_0 * _S1076.primal_0 / 24.0f;
        float _S1079 = ((0.0f - (_S1077 + _S1077) * 0.0416666679084301f) * _S1053 - _S1078 * 0.0f) / (_S1053 * _S1053);
        k_13 = _S1078 / _S1053;
        s_diff_k_5 = _S1079;
    }
    else
    {
        float _S1080 = _S1076.differential_0 * 0.5f;
        DiffPair_float_0 _S1081;
        (&_S1081)->primal_0 = 0.5f * _S1076.primal_0;
        (&_S1081)->differential_0 = _S1080;
        DiffPair_float_0 _S1082 = _d_sin_0(&_S1081);
        float _S1083 = 2.0f * _S1082.primal_0;
        float _S1084 = (_S1082.differential_0 * 2.0f * _S1073.primal_0 - _S1083 * _S1073.differential_0) / (_S1073.primal_0 * _S1073.primal_0);
        k_13 = _S1083 / _S1073.primal_0;
        s_diff_k_5 = _S1084;
    }
    float2  _S1085 = _S1049 * make_float2 (k_13);
    float2  _S1086 = _S1071 * make_float2 (k_13) + make_float2 (s_diff_k_5) * _S1049;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1087;
    (&_S1087)->primal_0 = _S1085;
    (&_S1087)->differential_0 = _S1086;
    FixedArray<float, 8>  _S1088 = dist_coeffs_36;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1089 = s_fwd_DistThinPrism_distort_0(&_S1087, &_S1088);
    float _S1090 = _S1089.differential_0.y * fy_9;
    *&(((&J_9)->rows + (int(0)))->y) = _S1089.differential_0.x * fx_9;
    *&(((&J_9)->rows + (int(1)))->y) = _S1090;
    float2  _S1091 = make_float2 (0.0f, 0.0f);
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1092;
    (&_S1092)->primal_0 = _S1049;
    (&_S1092)->differential_0 = _S1091;
    DiffPair_float_0 _S1093 = s_fwd_length_impl_0(&_S1092);
    DiffPair_float_0 _S1094;
    (&_S1094)->primal_0 = _S1093.primal_0;
    (&_S1094)->differential_0 = _S1093.differential_0;
    DiffPair_float_0 _S1095;
    (&_S1095)->primal_0 = _S1053;
    (&_S1095)->differential_0 = 1.0f;
    DiffPair_float_0 _S1096 = _d_atan2_0(&_S1094, &_S1095);
    if((_S1093.primal_0) < 9.99999997475242708e-07f)
    {
        float _S1097 = _S1096.differential_0 * _S1096.primal_0;
        float _S1098 = 1.0f - _S1096.primal_0 * _S1096.primal_0 / 24.0f;
        float _S1099 = ((0.0f - (_S1097 + _S1097) * 0.0416666679084301f) * _S1053 - _S1098) / (_S1053 * _S1053);
        k_13 = _S1098 / _S1053;
        s_diff_k_5 = _S1099;
    }
    else
    {
        float _S1100 = _S1096.differential_0 * 0.5f;
        DiffPair_float_0 _S1101;
        (&_S1101)->primal_0 = 0.5f * _S1096.primal_0;
        (&_S1101)->differential_0 = _S1100;
        DiffPair_float_0 _S1102 = _d_sin_0(&_S1101);
        float _S1103 = 2.0f * _S1102.primal_0;
        float _S1104 = (_S1102.differential_0 * 2.0f * _S1093.primal_0 - _S1103 * _S1093.differential_0) / (_S1093.primal_0 * _S1093.primal_0);
        k_13 = _S1103 / _S1093.primal_0;
        s_diff_k_5 = _S1104;
    }
    float2  _S1105 = _S1049 * make_float2 (k_13);
    float2  _S1106 = _S1091 * make_float2 (k_13) + make_float2 (s_diff_k_5) * _S1049;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1107;
    (&_S1107)->primal_0 = _S1105;
    (&_S1107)->differential_0 = _S1106;
    FixedArray<float, 8>  _S1108 = dist_coeffs_36;
    DiffPair_vectorx3Cfloatx2C2x3E_0 _S1109 = s_fwd_DistThinPrism_distort_0(&_S1107, &_S1108);
    float _S1110 = _S1109.differential_0.y * fy_9;
    *&(((&J_9)->rows + (int(0)))->z) = _S1109.differential_0.x * fx_9;
    *&(((&J_9)->rows + (int(1)))->z) = _S1110;
    return J_9;
}

inline __device__ float2  distort_point_prism(float2  uv_30, int camera_model_13, FixedArray<float, 8>  dist_coeffs_37)
{
    float2  _S1111;
    for(;;)
    {
        if(camera_model_13 == int(3))
        {
            _S1111 = uv_30;
            break;
        }
        float k_14;
        if(camera_model_13 == int(1))
        {
            float r_78 = length_0(uv_30);
            float theta_10 = (F32_atan((r_78)));
            if(r_78 < 0.00100000004749745f)
            {
                k_14 = 1.0f - theta_10 * theta_10 / 6.0f;
            }
            else
            {
                k_14 = theta_10 / r_78;
            }
            _S1111 = uv_30 * make_float2 (k_14);
        }
        else
        {
            if(camera_model_13 == int(2))
            {
                float r_79 = length_0(uv_30);
                float theta_11 = (F32_atan((r_79)));
                if(r_79 < 0.00100000004749745f)
                {
                    k_14 = 1.0f - theta_11 * theta_11 / 24.0f;
                }
                else
                {
                    k_14 = 2.0f * (F32_sin((0.5f * theta_11))) / r_79;
                }
                _S1111 = uv_30 * make_float2 (k_14);
            }
            else
            {
                _S1111 = uv_30;
            }
        }
        FixedArray<float, 8>  _S1112 = dist_coeffs_37;
        float2  _S1113 = DistThinPrism_distort_0(_S1111, &_S1112);
        _S1111 = _S1113;
        break;
    }
    return _S1111;
}

inline __device__ bool undistort_point_prism(float2  uv_31, int camera_model_14, FixedArray<float, 8>  dist_coeffs_38, float2  * uv_undist_5)
{
    bool _S1114;
    for(;;)
    {
        *uv_undist_5 = make_float2 (0.0f);
        if(camera_model_14 == int(3))
        {
            float lon_4 = uv_31.x;
            float lat_30 = uv_31.y;
            float cl_30 = (F32_cos((lat_30)));
            *uv_undist_5 = make_float2 (cl_30 * (F32_sin((lon_4))), (F32_sin((lat_30)))) / make_float2 ((F32_max((cl_30 * (F32_cos((lon_4)))), (9.999999960041972e-13f))));
            _S1114 = true;
            break;
        }
        FixedArray<float, 8>  _S1115 = dist_coeffs_38;
        float2  uv_u_30;
        bool _S1116 = undistort_point_2(uv_31, &_S1115, int(8), &uv_u_30);
        if(!_S1116)
        {
            _S1114 = false;
            break;
        }
        float2  _S1117 = uv_u_30;
        float3  raydir_6;
        if(camera_model_14 == int(1))
        {
            float r_80 = length_0(_S1117);
            float s_9;
            if(r_80 < 0.00100000004749745f)
            {
                s_9 = 1.0f - r_80 * r_80 / 6.0f;
            }
            else
            {
                s_9 = (F32_sin((r_80))) / r_80;
            }
            raydir_6 = make_float3 ((_S1117 * make_float2 (s_9)).x, (_S1117 * make_float2 (s_9)).y, (F32_cos((r_80))));
        }
        else
        {
            if(camera_model_14 == int(2))
            {
                float r_81 = length_0(_S1117);
                raydir_6 = make_float3 ((_S1117 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_81 * r_81)))))))).x, (_S1117 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_81 * r_81)))))))).y, 1.0f - 0.5f * r_81 * r_81);
            }
            else
            {
                raydir_6 = make_float3 (_S1117.x, _S1117.y, 1.0f);
            }
        }
        *uv_undist_5 = float2 {raydir_6.x, raydir_6.y} / make_float2 ((F32_max((raydir_6.z), (9.999999960041972e-13f))));
        _S1114 = true;
        break;
    }
    return _S1114;
}

inline __device__ bool unproject_point_prism(float2  uv_32, int camera_model_15, FixedArray<float, 8>  dist_coeffs_39, float3  * raydir_7)
{
    bool _S1118;
    for(;;)
    {
        if(camera_model_15 == int(4))
        {
            *raydir_7 = make_float3 (0.0f, 0.0f, 1.0f);
            _S1118 = true;
            break;
        }
        int3  _S1119 = make_int3 (int(0));
        float3  _S1120 = make_float3 ((float)_S1119.x, (float)_S1119.y, (float)_S1119.z);
        *raydir_7 = _S1120;
        if(camera_model_15 == int(3))
        {
            float lon_5 = uv_32.x;
            float lat_31 = uv_32.y;
            float cl_31 = (F32_cos((lat_31)));
            *raydir_7 = make_float3 (cl_31 * (F32_sin((lon_5))), (F32_sin((lat_31))), cl_31 * (F32_cos((lon_5))));
            _S1118 = true;
            break;
        }
        FixedArray<float, 8>  _S1121 = dist_coeffs_39;
        float2  uv_u_31;
        bool _S1122 = undistort_point_2(uv_32, &_S1121, int(8), &uv_u_31);
        if(!_S1122)
        {
            _S1118 = false;
            break;
        }
        float2  _S1123 = uv_u_31;
        if(camera_model_15 == int(1))
        {
            float r_82 = length_0(_S1123);
            float s_10;
            if(r_82 < 0.00100000004749745f)
            {
                s_10 = 1.0f - r_82 * r_82 / 6.0f;
            }
            else
            {
                s_10 = (F32_sin((r_82))) / r_82;
            }
            *raydir_7 = make_float3 ((_S1123 * make_float2 (s_10)).x, (_S1123 * make_float2 (s_10)).y, (F32_cos((r_82))));
        }
        else
        {
            if(camera_model_15 == int(2))
            {
                float r_83 = length_0(_S1123);
                *raydir_7 = make_float3 ((_S1123 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_83 * r_83)))))))).x, (_S1123 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_83 * r_83)))))))).y, 1.0f - 0.5f * r_83 * r_83);
            }
            else
            {
                *raydir_7 = make_float3 (_S1123.x, _S1123.y, 1.0f);
            }
        }
        _S1118 = true;
        break;
    }
    return _S1118;
}

inline __device__ bool generate_ray_prism(float2  uv_33, int camera_model_16, FixedArray<float, 8>  dist_coeffs_40, float3  * raydir_8)
{
    bool _S1124;
    for(;;)
    {
        if(camera_model_16 == int(4))
        {
            *raydir_8 = make_float3 (0.0f, 0.0f, 1.0f);
            _S1124 = true;
            break;
        }
        if(camera_model_16 == int(3))
        {
            float _S1125 = uv_33.x;
            if((F32_abs((_S1125))) > 3.14159274101257324f)
            {
                _S1124 = true;
            }
            else
            {
                _S1124 = (F32_abs((uv_33.y))) > 1.57079637050628662f;
            }
            if(_S1124)
            {
                int3  _S1126 = make_int3 (int(0));
                float3  _S1127 = make_float3 ((float)_S1126.x, (float)_S1126.y, (float)_S1126.z);
                *raydir_8 = _S1127;
                _S1124 = false;
                break;
            }
            float lat_32 = uv_33.y;
            float cl_32 = (F32_cos((lat_32)));
            *raydir_8 = make_float3 (cl_32 * (F32_sin((_S1125))), (F32_sin((lat_32))), cl_32 * (F32_cos((_S1125))));
            _S1124 = true;
            break;
        }
        FixedArray<float, 8>  _S1128 = dist_coeffs_40;
        float2  uv_u_32;
        bool _S1129 = undistort_point_2(uv_33, &_S1128, int(8), &uv_u_32);
        if(!_S1129)
        {
            int3  _S1130 = make_int3 (int(0));
            float3  _S1131 = make_float3 ((float)_S1130.x, (float)_S1130.y, (float)_S1130.z);
            *raydir_8 = _S1131;
            _S1124 = false;
            break;
        }
        float2  _S1132 = uv_u_32;
        if(camera_model_16 == int(1))
        {
            float r_84 = length_0(_S1132);
            if(r_84 >= 3.14159274101257324f)
            {
                int3  _S1133 = make_int3 (int(0));
                float3  _S1134 = make_float3 ((float)_S1133.x, (float)_S1133.y, (float)_S1133.z);
                *raydir_8 = _S1134;
                _S1124 = false;
                break;
            }
            float s_11;
            if(r_84 < 0.00100000004749745f)
            {
                s_11 = 1.0f - r_84 * r_84 / 6.0f;
            }
            else
            {
                s_11 = (F32_sin((r_84))) / r_84;
            }
            *raydir_8 = make_float3 ((_S1132 * make_float2 (s_11)).x, (_S1132 * make_float2 (s_11)).y, (F32_cos((r_84))));
        }
        else
        {
            if(camera_model_16 == int(2))
            {
                float r_85 = length_0(_S1132);
                if(r_85 >= 2.0f)
                {
                    int3  _S1135 = make_int3 (int(0));
                    float3  _S1136 = make_float3 ((float)_S1135.x, (float)_S1135.y, (float)_S1135.z);
                    *raydir_8 = _S1136;
                    _S1124 = false;
                    break;
                }
                *raydir_8 = make_float3 ((_S1132 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_85 * r_85)))))))).x, (_S1132 * make_float2 ((F32_sqrt(((F32_max((0.0f), (1.0f - 0.25f * r_85 * r_85)))))))).y, 1.0f - 0.5f * r_85 * r_85);
            }
            else
            {
                *raydir_8 = make_float3 (_S1132.x, _S1132.y, 1.0f);
            }
        }
        *raydir_8 = normalize_0(*raydir_8);
        _S1124 = true;
        break;
    }
    return _S1124;
}

inline __device__ bool pixel_rect_quad_prism(int camera_model_17, float4  intrins_25, FixedArray<float, 8>  dist_coeffs_41, float2  lo_5, float2  hi_5, float3  * q0_5, float3  * q1_5, float3  * q2_5, float3  * q3_5)
{
    FixedArray<float, 8>  _S1137 = dist_coeffs_41;
    bool _S1138 = pixel_rect_quad_2(camera_model_17, intrins_25, &_S1137, lo_5, hi_5, q0_5, q1_5, q2_5, q3_5);
    return _S1138;
}

inline __device__ void _d_mul_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * left_5, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * right_5, float3  dOut_9)
{
    float _S1139 = (*right_5).primal_0.rows[int(0)].x * dOut_9.x;
    Matrix<float, 3, 3>  right_d_result_2;
    *&(((&right_d_result_2)->rows + (int(0)))->x) = (*left_5).primal_0.x * dOut_9.x;
    float sum_10 = _S1139 + (*right_5).primal_0.rows[int(0)].y * dOut_9.y;
    *&(((&right_d_result_2)->rows + (int(0)))->y) = (*left_5).primal_0.x * dOut_9.y;
    float sum_11 = sum_10 + (*right_5).primal_0.rows[int(0)].z * dOut_9.z;
    *&(((&right_d_result_2)->rows + (int(0)))->z) = (*left_5).primal_0.x * dOut_9.z;
    float3  left_d_result_2;
    *&((&left_d_result_2)->x) = sum_11;
    float _S1140 = (*right_5).primal_0.rows[int(1)].x * dOut_9.x;
    *&(((&right_d_result_2)->rows + (int(1)))->x) = (*left_5).primal_0.y * dOut_9.x;
    float sum_12 = _S1140 + (*right_5).primal_0.rows[int(1)].y * dOut_9.y;
    *&(((&right_d_result_2)->rows + (int(1)))->y) = (*left_5).primal_0.y * dOut_9.y;
    float sum_13 = sum_12 + (*right_5).primal_0.rows[int(1)].z * dOut_9.z;
    *&(((&right_d_result_2)->rows + (int(1)))->z) = (*left_5).primal_0.y * dOut_9.z;
    *&((&left_d_result_2)->y) = sum_13;
    float _S1141 = (*right_5).primal_0.rows[int(2)].x * dOut_9.x;
    *&(((&right_d_result_2)->rows + (int(2)))->x) = (*left_5).primal_0.z * dOut_9.x;
    float sum_14 = _S1141 + (*right_5).primal_0.rows[int(2)].y * dOut_9.y;
    *&(((&right_d_result_2)->rows + (int(2)))->y) = (*left_5).primal_0.z * dOut_9.y;
    float sum_15 = sum_14 + (*right_5).primal_0.rows[int(2)].z * dOut_9.z;
    *&(((&right_d_result_2)->rows + (int(2)))->z) = (*left_5).primal_0.z * dOut_9.z;
    *&((&left_d_result_2)->z) = sum_15;
    left_5->primal_0 = (*left_5).primal_0;
    left_5->differential_0 = left_d_result_2;
    right_5->primal_0 = (*right_5).primal_0;
    right_5->differential_0 = right_d_result_2;
    return;
}

inline __device__ float3  mul_3(float3  left_6, Matrix<float, 3, 3>  right_6)
{
    float3  result_12;
    int j_1 = int(0);
    for(;;)
    {
        if(j_1 < int(3))
        {
        }
        else
        {
            break;
        }
        int i_7 = int(0);
        float sum_16 = 0.0f;
        for(;;)
        {
            if(i_7 < int(3))
            {
            }
            else
            {
                break;
            }
            float sum_17 = sum_16 + _slang_vector_get_element(left_6, i_7) * _slang_vector_get_element(right_6.rows[i_7], j_1);
            i_7 = i_7 + int(1);
            sum_16 = sum_17;
        }
        *_slang_vector_get_element_ptr(&result_12, j_1) = sum_16;
        j_1 = j_1 + int(1);
    }
    return result_12;
}

inline __device__ float3  transform_ray_o(Matrix<float, 3, 3>  R_0, float3  t_0)
{
    return - mul_3(t_0, R_0);
}

inline __device__ float3  transform_ray_d(Matrix<float, 3, 3>  R_1, float3  raydir_9)
{
    return mul_3(raydir_9, R_1);
}

inline __device__ float3  undo_transform_ray_d(Matrix<float, 3, 3>  R_2, float3  raydir_10)
{
    return mul_3(raydir_10, transpose_0(R_2));
}

inline __device__ void s_bwd_prop_mul_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1142, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1143, float3  _S1144)
{
    _d_mul_1(_S1142, _S1143, _S1144);
    return;
}

inline __device__ void s_bwd_prop_transform_ray_o_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpR_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpt_0, float3  _s_dOut_0)
{
    float3  _S1145 = - _s_dOut_0;
    float3  _S1146 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1147;
    (&_S1147)->primal_0 = (*dpt_0).primal_0;
    (&_S1147)->differential_0 = _S1146;
    Matrix<float, 3, 3>  _S1148 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1149;
    (&_S1149)->primal_0 = (*dpR_0).primal_0;
    (&_S1149)->differential_0 = _S1148;
    s_bwd_prop_mul_0(&_S1147, &_S1149, _S1145);
    dpt_0->primal_0 = (*dpt_0).primal_0;
    dpt_0->differential_0 = _S1147.differential_0;
    dpR_0->primal_0 = (*dpR_0).primal_0;
    dpR_0->differential_0 = _S1149.differential_0;
    return;
}

inline __device__ void s_bwd_transform_ray_o_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1150, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1151, float3  _S1152)
{
    s_bwd_prop_transform_ray_o_0(_S1150, _S1151, _S1152);
    return;
}

inline __device__ void transform_ray_o_vjp(Matrix<float, 3, 3>  R_3, float3  t_1, float3  v_ray_o_0, Matrix<float, 3, 3>  * v_R_0, float3  * v_t_0)
{
    Matrix<float, 3, 3>  _S1153 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_R_0;
    (&dp_R_0)->primal_0 = R_3;
    (&dp_R_0)->differential_0 = _S1153;
    float3  _S1154 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_t_0;
    (&dp_t_0)->primal_0 = t_1;
    (&dp_t_0)->differential_0 = _S1154;
    s_bwd_transform_ray_o_0(&dp_R_0, &dp_t_0, v_ray_o_0);
    *v_R_0 = dp_R_0.differential_0;
    *v_t_0 = dp_t_0.differential_0;
    return;
}

inline __device__ void s_bwd_prop_transform_ray_d_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpR_1, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpraydir_0, float3  _s_dOut_1)
{
    float3  _S1155 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1156;
    (&_S1156)->primal_0 = (*dpraydir_0).primal_0;
    (&_S1156)->differential_0 = _S1155;
    Matrix<float, 3, 3>  _S1157 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1158;
    (&_S1158)->primal_0 = (*dpR_1).primal_0;
    (&_S1158)->differential_0 = _S1157;
    s_bwd_prop_mul_0(&_S1156, &_S1158, _s_dOut_1);
    dpraydir_0->primal_0 = (*dpraydir_0).primal_0;
    dpraydir_0->differential_0 = _S1156.differential_0;
    dpR_1->primal_0 = (*dpR_1).primal_0;
    dpR_1->differential_0 = _S1158.differential_0;
    return;
}

inline __device__ void s_bwd_transform_ray_d_0(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1159, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1160, float3  _S1161)
{
    s_bwd_prop_transform_ray_d_0(_S1159, _S1160, _S1161);
    return;
}

inline __device__ void transform_ray_d_vjp(Matrix<float, 3, 3>  R_4, float3  raydir_11, float3  v_ray_d_0, Matrix<float, 3, 3>  * v_R_1, float3  * v_raydir_0)
{
    Matrix<float, 3, 3>  _S1162 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_R_1;
    (&dp_R_1)->primal_0 = R_4;
    (&dp_R_1)->differential_0 = _S1162;
    float3  _S1163 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_raydir_0;
    (&dp_raydir_0)->primal_0 = raydir_11;
    (&dp_raydir_0)->differential_0 = _S1163;
    s_bwd_transform_ray_d_0(&dp_R_1, &dp_raydir_0, v_ray_d_0);
    *v_R_1 = dp_R_1.differential_0;
    *v_raydir_0 = dp_raydir_0.differential_0;
    return;
}

inline __device__ void _d_exp_0(DiffPair_float_0 * dpx_10, float dOut_10)
{
    float _S1164 = (F32_exp(((*dpx_10).primal_0))) * dOut_10;
    dpx_10->primal_0 = (*dpx_10).primal_0;
    dpx_10->differential_0 = _S1164;
    return;
}

inline __device__ float3  exp_0(float3  x_27)
{
    float3  result_13;
    int i_8 = int(0);
    for(;;)
    {
        if(i_8 < int(3))
        {
        }
        else
        {
            break;
        }
        *_slang_vector_get_element_ptr(&result_13, i_8) = (F32_exp((_slang_vector_get_element(x_27, i_8))));
        i_8 = i_8 + int(1);
    }
    return result_13;
}

inline __device__ void _d_exp_vector_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpx_11, float3  dOut_11)
{
    float3  _S1165 = exp_0((*dpx_11).primal_0) * dOut_11;
    dpx_11->primal_0 = (*dpx_11).primal_0;
    dpx_11->differential_0 = _S1165;
    return;
}

inline __device__ Matrix<float, 3, 3>  compute_3dgut_iscl_rot(float4  quat_5, float3  scale_4)
{
    float x_28 = quat_5.y;
    float x2_5 = x_28 * x_28;
    float y2_5 = quat_5.z * quat_5.z;
    float z2_5 = quat_5.w * quat_5.w;
    float xy_5 = quat_5.y * quat_5.z;
    float xz_5 = quat_5.y * quat_5.w;
    float yz_5 = quat_5.z * quat_5.w;
    float wx_5 = quat_5.x * quat_5.y;
    float wy_5 = quat_5.x * quat_5.z;
    float wz_5 = quat_5.x * quat_5.w;
    float3  _S1166 = exp_0(- scale_4);
    return mul_1(makeMatrix<float, 3, 3> (_S1166.x, 0.0f, 0.0f, 0.0f, _S1166.y, 0.0f, 0.0f, 0.0f, _S1166.z), transpose_0(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_5 + z2_5), 2.0f * (xy_5 + wz_5), 2.0f * (xz_5 - wy_5), 2.0f * (xy_5 - wz_5), 1.0f - 2.0f * (x2_5 + z2_5), 2.0f * (yz_5 + wx_5), 2.0f * (xz_5 + wy_5), 2.0f * (yz_5 - wx_5), 1.0f - 2.0f * (x2_5 + y2_5)))));
}

struct DiffPair_vectorx3Cfloatx2C4x3E_0
{
    float4  primal_0;
    float4  differential_0;
};

inline __device__ float3  s_primal_ctx_exp_0(float3  _S1167)
{
    return exp_0(_S1167);
}

inline __device__ void s_bwd_prop_mul_1(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1168, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1169, Matrix<float, 3, 3>  _S1170)
{
    mul_0(_S1168, _S1169, _S1170);
    return;
}

inline __device__ void s_bwd_prop_exp_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1171, float3  _S1172)
{
    _d_exp_vector_0(_S1171, _S1172);
    return;
}

inline __device__ void s_bwd_prop_compute_3dgut_iscl_rot_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * dpquat_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpscale_0, Matrix<float, 3, 3>  _s_dOut_2)
{
    float _S1173 = (*dpquat_0).primal_0.y;
    float x2_6 = _S1173 * _S1173;
    float y2_6 = (*dpquat_0).primal_0.z * (*dpquat_0).primal_0.z;
    float z2_6 = (*dpquat_0).primal_0.w * (*dpquat_0).primal_0.w;
    float xy_6 = (*dpquat_0).primal_0.y * (*dpquat_0).primal_0.z;
    float xz_6 = (*dpquat_0).primal_0.y * (*dpquat_0).primal_0.w;
    float yz_6 = (*dpquat_0).primal_0.z * (*dpquat_0).primal_0.w;
    float wx_6 = (*dpquat_0).primal_0.x * (*dpquat_0).primal_0.y;
    float wy_6 = (*dpquat_0).primal_0.x * (*dpquat_0).primal_0.z;
    float wz_6 = (*dpquat_0).primal_0.x * (*dpquat_0).primal_0.w;
    float3  _S1174 = - (*dpscale_0).primal_0;
    float3  _S1175 = s_primal_ctx_exp_0(_S1174);
    Matrix<float, 3, 3>  _S1176 = transpose_0(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_6 + z2_6), 2.0f * (xy_6 + wz_6), 2.0f * (xz_6 - wy_6), 2.0f * (xy_6 - wz_6), 1.0f - 2.0f * (x2_6 + z2_6), 2.0f * (yz_6 + wx_6), 2.0f * (xz_6 + wy_6), 2.0f * (yz_6 - wx_6), 1.0f - 2.0f * (x2_6 + y2_6))));
    Matrix<float, 3, 3>  _S1177 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1178;
    (&_S1178)->primal_0 = makeMatrix<float, 3, 3> (_S1175.x, 0.0f, 0.0f, 0.0f, _S1175.y, 0.0f, 0.0f, 0.0f, _S1175.z);
    (&_S1178)->differential_0 = _S1177;
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1179;
    (&_S1179)->primal_0 = _S1176;
    (&_S1179)->differential_0 = _S1177;
    s_bwd_prop_mul_1(&_S1178, &_S1179, _s_dOut_2);
    Matrix<float, 3, 3>  _S1180 = transpose_0(_S1179.differential_0);
    float3  _S1181 = make_float3 (_S1178.differential_0.rows[int(0)].x, _S1178.differential_0.rows[int(1)].y, _S1178.differential_0.rows[int(2)].z);
    float3  _S1182 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1183;
    (&_S1183)->primal_0 = _S1174;
    (&_S1183)->differential_0 = _S1182;
    s_bwd_prop_exp_0(&_S1183, _S1181);
    float3  _S1184 = - _S1183.differential_0;
    Matrix<float, 3, 3>  _S1185 = transpose_0(_S1180);
    float _S1186 = 2.0f * - _S1185.rows[int(2)].z;
    float _S1187 = 2.0f * _S1185.rows[int(2)].y;
    float _S1188 = 2.0f * _S1185.rows[int(2)].x;
    float _S1189 = 2.0f * _S1185.rows[int(1)].z;
    float _S1190 = 2.0f * - _S1185.rows[int(1)].y;
    float _S1191 = 2.0f * _S1185.rows[int(1)].x;
    float _S1192 = 2.0f * _S1185.rows[int(0)].z;
    float _S1193 = 2.0f * _S1185.rows[int(0)].y;
    float _S1194 = 2.0f * - _S1185.rows[int(0)].x;
    float _S1195 = - _S1191 + _S1193;
    float _S1196 = _S1188 + - _S1192;
    float _S1197 = - _S1187 + _S1189;
    float _S1198 = _S1187 + _S1189;
    float _S1199 = _S1188 + _S1192;
    float _S1200 = _S1191 + _S1193;
    float _S1201 = (*dpquat_0).primal_0.w * (_S1190 + _S1194);
    float _S1202 = (*dpquat_0).primal_0.z * (_S1186 + _S1194);
    float _S1203 = (*dpquat_0).primal_0.y * (_S1186 + _S1190);
    float _S1204 = (*dpquat_0).primal_0.x * _S1195 + (*dpquat_0).primal_0.z * _S1198 + (*dpquat_0).primal_0.y * _S1199 + _S1201 + _S1201;
    float _S1205 = (*dpquat_0).primal_0.x * _S1196 + (*dpquat_0).primal_0.w * _S1198 + (*dpquat_0).primal_0.y * _S1200 + _S1202 + _S1202;
    float _S1206 = (*dpquat_0).primal_0.x * _S1197 + (*dpquat_0).primal_0.w * _S1199 + (*dpquat_0).primal_0.z * _S1200 + _S1203 + _S1203;
    float _S1207 = (*dpquat_0).primal_0.w * _S1195 + (*dpquat_0).primal_0.z * _S1196 + (*dpquat_0).primal_0.y * _S1197;
    dpscale_0->primal_0 = (*dpscale_0).primal_0;
    dpscale_0->differential_0 = _S1184;
    float4  _S1208 = make_float4 (0.0f);
    *&((&_S1208)->w) = _S1204;
    *&((&_S1208)->z) = _S1205;
    *&((&_S1208)->y) = _S1206;
    *&((&_S1208)->x) = _S1207;
    dpquat_0->primal_0 = (*dpquat_0).primal_0;
    dpquat_0->differential_0 = _S1208;
    return;
}

inline __device__ void s_bwd_compute_3dgut_iscl_rot_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * _S1209, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1210, Matrix<float, 3, 3>  _S1211)
{
    s_bwd_prop_compute_3dgut_iscl_rot_0(_S1209, _S1210, _S1211);
    return;
}

inline __device__ void compute_3dgut_iscl_rot_vjp(float4  quat_6, float3  scale_5, Matrix<float, 3, 3>  v_iscl_rot_0, float4  * v_quat_0, float3  * v_scale_0)
{
    float4  _S1212 = make_float4 (0.0f);
    DiffPair_vectorx3Cfloatx2C4x3E_0 dp_quat_0;
    (&dp_quat_0)->primal_0 = quat_6;
    (&dp_quat_0)->differential_0 = _S1212;
    float3  _S1213 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_scale_0;
    (&dp_scale_0)->primal_0 = scale_5;
    (&dp_scale_0)->differential_0 = _S1213;
    s_bwd_compute_3dgut_iscl_rot_0(&dp_quat_0, &dp_scale_0, v_iscl_rot_0);
    *v_quat_0 = dp_quat_0.differential_0;
    *v_scale_0 = dp_scale_0.differential_0;
    return;
}

inline __device__ float evaluate_alpha_3dgs(float3  mean_0, Matrix<float, 3, 3>  iscl_rot_0, float opacity_0, float3  ray_o_0, float3  ray_d_0)
{
    float3  grd_0 = mul_2(iscl_rot_0, ray_d_0);
    float3  gcrod_0 = cross_0(grd_0, mul_2(iscl_rot_0, ray_o_0 - mean_0));
    return opacity_0 * (F32_exp((-0.5f * dot_1(gcrod_0, gcrod_0) / dot_1(grd_0, grd_0))));
}

inline __device__ float3  s_primal_ctx_mul_0(Matrix<float, 3, 3>  _S1214, float3  _S1215)
{
    return mul_2(_S1214, _S1215);
}

inline __device__ float3  s_primal_ctx_cross_0(float3  _S1216, float3  _S1217)
{
    return cross_0(_S1216, _S1217);
}

inline __device__ float s_primal_ctx_dot_0(float3  _S1218, float3  _S1219)
{
    return dot_1(_S1218, _S1219);
}

inline __device__ float s_primal_ctx_exp_1(float _S1220)
{
    return (F32_exp((_S1220)));
}

inline __device__ void s_bwd_prop_exp_1(DiffPair_float_0 * _S1221, float _S1222)
{
    _d_exp_0(_S1221, _S1222);
    return;
}

inline __device__ void s_bwd_prop_dot_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1223, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1224, float _S1225)
{
    _d_dot_1(_S1223, _S1224, _S1225);
    return;
}

inline __device__ void s_bwd_prop_cross_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1226, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1227, float3  _S1228)
{
    _d_cross_0(_S1226, _S1227, _S1228);
    return;
}

inline __device__ void s_bwd_prop_mul_2(DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1229, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1230, float3  _S1231)
{
    _d_mul_0(_S1229, _S1230, _S1231);
    return;
}

inline __device__ void s_bwd_prop_evaluate_alpha_3dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpmean_0, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpiscl_rot_0, DiffPair_float_0 * dpopacity_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_o_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_d_0, float _s_dOut_3)
{
    float3  _S1232 = (*dpray_o_0).primal_0 - (*dpmean_0).primal_0;
    float3  _S1233 = s_primal_ctx_mul_0((*dpiscl_rot_0).primal_0, _S1232);
    float3  _S1234 = s_primal_ctx_mul_0((*dpiscl_rot_0).primal_0, (*dpray_d_0).primal_0);
    float3  _S1235 = s_primal_ctx_cross_0(_S1234, _S1233);
    float _S1236 = -0.5f * s_primal_ctx_dot_0(_S1235, _S1235);
    float _S1237 = s_primal_ctx_dot_0(_S1234, _S1234);
    float _S1238 = _S1236 / _S1237;
    float _S1239 = _S1237 * _S1237;
    float _S1240 = (*dpopacity_0).primal_0 * _s_dOut_3;
    float _S1241 = s_primal_ctx_exp_1(_S1238) * _s_dOut_3;
    DiffPair_float_0 _S1242;
    (&_S1242)->primal_0 = _S1238;
    (&_S1242)->differential_0 = 0.0f;
    s_bwd_prop_exp_1(&_S1242, _S1240);
    float _S1243 = _S1242.differential_0 / _S1239;
    float _S1244 = _S1236 * - _S1243;
    float _S1245 = _S1237 * _S1243;
    float3  _S1246 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1247;
    (&_S1247)->primal_0 = _S1234;
    (&_S1247)->differential_0 = _S1246;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1248;
    (&_S1248)->primal_0 = _S1234;
    (&_S1248)->differential_0 = _S1246;
    s_bwd_prop_dot_0(&_S1247, &_S1248, _S1244);
    float _S1249 = -0.5f * _S1245;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1250;
    (&_S1250)->primal_0 = _S1235;
    (&_S1250)->differential_0 = _S1246;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1251;
    (&_S1251)->primal_0 = _S1235;
    (&_S1251)->differential_0 = _S1246;
    s_bwd_prop_dot_0(&_S1250, &_S1251, _S1249);
    float3  _S1252 = _S1251.differential_0 + _S1250.differential_0;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1253;
    (&_S1253)->primal_0 = _S1234;
    (&_S1253)->differential_0 = _S1246;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1254;
    (&_S1254)->primal_0 = _S1233;
    (&_S1254)->differential_0 = _S1246;
    s_bwd_prop_cross_0(&_S1253, &_S1254, _S1252);
    float3  _S1255 = _S1248.differential_0 + _S1247.differential_0 + _S1253.differential_0;
    Matrix<float, 3, 3>  _S1256 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1257;
    (&_S1257)->primal_0 = (*dpiscl_rot_0).primal_0;
    (&_S1257)->differential_0 = _S1256;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1258;
    (&_S1258)->primal_0 = (*dpray_d_0).primal_0;
    (&_S1258)->differential_0 = _S1246;
    s_bwd_prop_mul_2(&_S1257, &_S1258, _S1255);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1259;
    (&_S1259)->primal_0 = (*dpiscl_rot_0).primal_0;
    (&_S1259)->differential_0 = _S1256;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1260;
    (&_S1260)->primal_0 = _S1232;
    (&_S1260)->differential_0 = _S1246;
    s_bwd_prop_mul_2(&_S1259, &_S1260, _S1254.differential_0);
    float3  _S1261 = - _S1260.differential_0;
    dpray_d_0->primal_0 = (*dpray_d_0).primal_0;
    dpray_d_0->differential_0 = _S1258.differential_0;
    dpray_o_0->primal_0 = (*dpray_o_0).primal_0;
    dpray_o_0->differential_0 = _S1260.differential_0;
    dpopacity_0->primal_0 = (*dpopacity_0).primal_0;
    dpopacity_0->differential_0 = _S1241;
    Matrix<float, 3, 3>  _S1262 = _S1257.differential_0 + _S1259.differential_0;
    dpiscl_rot_0->primal_0 = (*dpiscl_rot_0).primal_0;
    dpiscl_rot_0->differential_0 = _S1262;
    dpmean_0->primal_0 = (*dpmean_0).primal_0;
    dpmean_0->differential_0 = _S1261;
    return;
}

inline __device__ void s_bwd_evaluate_alpha_3dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1263, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1264, DiffPair_float_0 * _S1265, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1266, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1267, float _S1268)
{
    s_bwd_prop_evaluate_alpha_3dgs_0(_S1263, _S1264, _S1265, _S1266, _S1267, _S1268);
    return;
}

inline __device__ void evaluate_alpha_3dgs_vjp(float3  mean_1, Matrix<float, 3, 3>  iscl_rot_1, float opacity_1, float3  ray_o_1, float3  ray_d_1, float v_alpha_0, float3  * v_mean_0, Matrix<float, 3, 3>  * v_iscl_rot_1, float * v_opacity_0, float3  * v_ray_o_1, float3  * v_ray_d_1)
{
    float3  _S1269 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_mean_0;
    (&dp_mean_0)->primal_0 = mean_1;
    (&dp_mean_0)->differential_0 = _S1269;
    Matrix<float, 3, 3>  _S1270 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_iscl_rot_0;
    (&dp_iscl_rot_0)->primal_0 = iscl_rot_1;
    (&dp_iscl_rot_0)->differential_0 = _S1270;
    DiffPair_float_0 dp_opacity_0;
    (&dp_opacity_0)->primal_0 = opacity_1;
    (&dp_opacity_0)->differential_0 = 0.0f;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_o_0;
    (&dp_ray_o_0)->primal_0 = ray_o_1;
    (&dp_ray_o_0)->differential_0 = _S1269;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_d_0;
    (&dp_ray_d_0)->primal_0 = ray_d_1;
    (&dp_ray_d_0)->differential_0 = _S1269;
    s_bwd_evaluate_alpha_3dgs_0(&dp_mean_0, &dp_iscl_rot_0, &dp_opacity_0, &dp_ray_o_0, &dp_ray_d_0, v_alpha_0);
    *v_mean_0 = dp_mean_0.differential_0;
    *v_iscl_rot_1 = dp_iscl_rot_0.differential_0;
    *v_opacity_0 = dp_opacity_0.differential_0;
    *v_ray_o_1 = dp_ray_o_0.differential_0;
    *v_ray_d_1 = dp_ray_d_0.differential_0;
    return;
}

inline __device__ void evaluate_color_3dgs(float3  mean_2, Matrix<float, 3, 3>  iscl_rot_2, float opacity_2, float3  rgb_0, float3  ray_o_2, float3  ray_d_2, float3  * out_rgb_0, float * depth_0)
{
    *out_rgb_0 = rgb_0;
    float3  grd_1 = mul_2(iscl_rot_2, ray_d_2);
    *depth_0 = - dot_1(mul_2(iscl_rot_2, ray_o_2 - mean_2), grd_1) / dot_1(grd_1, grd_1);
    return;
}

inline __device__ void s_bwd_prop_evaluate_color_3dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpmean_1, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpiscl_rot_1, DiffPair_float_0 * dpopacity_1, DiffPair_vectorx3Cfloatx2C3x3E_0 * dprgb_0, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_o_1, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_d_1, float3  dpout_rgb_0, float dpdepth_0)
{
    float3  _S1271 = (*dpray_o_1).primal_0 - (*dpmean_1).primal_0;
    float3  _S1272 = s_primal_ctx_mul_0((*dpiscl_rot_1).primal_0, _S1271);
    float3  _S1273 = s_primal_ctx_mul_0((*dpiscl_rot_1).primal_0, (*dpray_d_1).primal_0);
    float _S1274 = s_primal_ctx_dot_0(_S1273, _S1273);
    float _S1275 = dpdepth_0 / (_S1274 * _S1274);
    float _S1276 = - s_primal_ctx_dot_0(_S1272, _S1273) * - _S1275;
    float _S1277 = _S1274 * _S1275;
    float3  _S1278 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1279;
    (&_S1279)->primal_0 = _S1273;
    (&_S1279)->differential_0 = _S1278;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1280;
    (&_S1280)->primal_0 = _S1273;
    (&_S1280)->differential_0 = _S1278;
    s_bwd_prop_dot_0(&_S1279, &_S1280, _S1276);
    float _S1281 = - _S1277;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1282;
    (&_S1282)->primal_0 = _S1272;
    (&_S1282)->differential_0 = _S1278;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1283;
    (&_S1283)->primal_0 = _S1273;
    (&_S1283)->differential_0 = _S1278;
    s_bwd_prop_dot_0(&_S1282, &_S1283, _S1281);
    float3  _S1284 = _S1280.differential_0 + _S1279.differential_0 + _S1283.differential_0;
    Matrix<float, 3, 3>  _S1285 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1286;
    (&_S1286)->primal_0 = (*dpiscl_rot_1).primal_0;
    (&_S1286)->differential_0 = _S1285;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1287;
    (&_S1287)->primal_0 = (*dpray_d_1).primal_0;
    (&_S1287)->differential_0 = _S1278;
    s_bwd_prop_mul_2(&_S1286, &_S1287, _S1284);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1288;
    (&_S1288)->primal_0 = (*dpiscl_rot_1).primal_0;
    (&_S1288)->differential_0 = _S1285;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1289;
    (&_S1289)->primal_0 = _S1271;
    (&_S1289)->differential_0 = _S1278;
    s_bwd_prop_mul_2(&_S1288, &_S1289, _S1282.differential_0);
    float3  _S1290 = - _S1289.differential_0;
    dpray_d_1->primal_0 = (*dpray_d_1).primal_0;
    dpray_d_1->differential_0 = _S1287.differential_0;
    dpray_o_1->primal_0 = (*dpray_o_1).primal_0;
    dpray_o_1->differential_0 = _S1289.differential_0;
    dprgb_0->primal_0 = (*dprgb_0).primal_0;
    dprgb_0->differential_0 = dpout_rgb_0;
    dpopacity_1->primal_0 = (*dpopacity_1).primal_0;
    dpopacity_1->differential_0 = 0.0f;
    Matrix<float, 3, 3>  _S1291 = _S1286.differential_0 + _S1288.differential_0;
    dpiscl_rot_1->primal_0 = (*dpiscl_rot_1).primal_0;
    dpiscl_rot_1->differential_0 = _S1291;
    dpmean_1->primal_0 = (*dpmean_1).primal_0;
    dpmean_1->differential_0 = _S1290;
    return;
}

inline __device__ void s_bwd_evaluate_color_3dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1292, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1293, DiffPair_float_0 * _S1294, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1295, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1296, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1297, float3  _S1298, float _S1299)
{
    s_bwd_prop_evaluate_color_3dgs_0(_S1292, _S1293, _S1294, _S1295, _S1296, _S1297, _S1298, _S1299);
    return;
}

inline __device__ void evaluate_color_3dgs_vjp(float3  mean_3, Matrix<float, 3, 3>  iscl_rot_3, float opacity_3, float3  rgb_1, float3  ray_o_3, float3  ray_d_3, float3  v_out_rgb_0, float v_depth_0, float3  * v_mean_1, Matrix<float, 3, 3>  * v_iscl_rot_2, float * v_opacity_1, float3  * v_rgb_0, float3  * v_ray_o_2, float3  * v_ray_d_2)
{
    float3  _S1300 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_mean_1;
    (&dp_mean_1)->primal_0 = mean_3;
    (&dp_mean_1)->differential_0 = _S1300;
    Matrix<float, 3, 3>  _S1301 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_iscl_rot_1;
    (&dp_iscl_rot_1)->primal_0 = iscl_rot_3;
    (&dp_iscl_rot_1)->differential_0 = _S1301;
    DiffPair_float_0 dp_opacity_1;
    (&dp_opacity_1)->primal_0 = opacity_3;
    (&dp_opacity_1)->differential_0 = 0.0f;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_rgb_0;
    (&dp_rgb_0)->primal_0 = rgb_1;
    (&dp_rgb_0)->differential_0 = _S1300;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_o_1;
    (&dp_ray_o_1)->primal_0 = ray_o_3;
    (&dp_ray_o_1)->differential_0 = _S1300;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_d_1;
    (&dp_ray_d_1)->primal_0 = ray_d_3;
    (&dp_ray_d_1)->differential_0 = _S1300;
    s_bwd_evaluate_color_3dgs_0(&dp_mean_1, &dp_iscl_rot_1, &dp_opacity_1, &dp_rgb_0, &dp_ray_o_1, &dp_ray_d_1, v_out_rgb_0, v_depth_0);
    *v_mean_1 = dp_mean_1.differential_0;
    *v_iscl_rot_2 = dp_iscl_rot_1.differential_0;
    *v_opacity_1 = dp_opacity_1.differential_0;
    *v_rgb_0 = dp_rgb_0.differential_0;
    *v_ray_o_2 = dp_ray_o_1.differential_0;
    *v_ray_d_2 = dp_ray_d_1.differential_0;
    return;
}

inline __device__ void evaluate_color_3dgs_normal(float3  mean_4, Matrix<float, 3, 3>  iscl_rot_4, float opacity_4, float3  rgb_2, float3  ray_o_4, float3  ray_d_4, float3  * out_rgb_1, float * depth_1, float3  * normal_0)
{
    *out_rgb_1 = rgb_2;
    float3  gro_0 = mul_2(iscl_rot_4, ray_o_4 - mean_4);
    float3  grd_2 = mul_2(iscl_rot_4, ray_d_4);
    float _S1302 = - dot_1(gro_0, grd_2) / dot_1(grd_2, grd_2);
    *depth_1 = _S1302;
    float3  n_3 = mul_3(gro_0 + make_float3 (2.0f * _S1302) * grd_2, iscl_rot_4);
    *normal_0 = - n_3 * make_float3 ((F32_rsqrt((dot_1(n_3, n_3)))));
    return;
}

inline __device__ float3  s_primal_ctx_mul_1(float3  _S1303, Matrix<float, 3, 3>  _S1304)
{
    return mul_3(_S1303, _S1304);
}

inline __device__ float s_primal_ctx_rsqrt_0(float _S1305)
{
    return (F32_rsqrt((_S1305)));
}

inline __device__ void s_bwd_prop_rsqrt_0(DiffPair_float_0 * _S1306, float _S1307)
{
    _d_rsqrt_0(_S1306, _S1307);
    return;
}

inline __device__ void s_bwd_prop_evaluate_color_3dgs_normal_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpmean_2, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpiscl_rot_2, DiffPair_float_0 * dpopacity_2, DiffPair_vectorx3Cfloatx2C3x3E_0 * dprgb_1, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_o_2, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_d_2, float3  dpout_rgb_1, float dpdepth_1, float3  dpnormal_0)
{
    float3  _S1308 = (*dpray_o_2).primal_0 - (*dpmean_2).primal_0;
    float3  _S1309 = s_primal_ctx_mul_0((*dpiscl_rot_2).primal_0, _S1308);
    float3  _S1310 = s_primal_ctx_mul_0((*dpiscl_rot_2).primal_0, (*dpray_d_2).primal_0);
    float _S1311 = s_primal_ctx_dot_0(_S1310, _S1310);
    float _S1312 = - s_primal_ctx_dot_0(_S1309, _S1310);
    float _S1313 = _S1311 * _S1311;
    float _S1314 = 2.0f * (_S1312 / _S1311);
    float3  _S1315 = make_float3 (_S1314);
    float3  _S1316 = _S1309 + make_float3 (_S1314) * _S1310;
    float3  _S1317 = s_primal_ctx_mul_1(_S1316, (*dpiscl_rot_2).primal_0);
    float _S1318 = s_primal_ctx_dot_0(_S1317, _S1317);
    float3  _S1319 = - _S1317 * dpnormal_0;
    float3  _S1320 = make_float3 (s_primal_ctx_rsqrt_0(_S1318)) * dpnormal_0;
    float _S1321 = _S1319.x + _S1319.y + _S1319.z;
    DiffPair_float_0 _S1322;
    (&_S1322)->primal_0 = _S1318;
    (&_S1322)->differential_0 = 0.0f;
    s_bwd_prop_rsqrt_0(&_S1322, _S1321);
    float3  _S1323 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1324;
    (&_S1324)->primal_0 = _S1317;
    (&_S1324)->differential_0 = _S1323;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1325;
    (&_S1325)->primal_0 = _S1317;
    (&_S1325)->differential_0 = _S1323;
    s_bwd_prop_dot_0(&_S1324, &_S1325, _S1322.differential_0);
    float3  _S1326 = _S1325.differential_0 + _S1324.differential_0 + - _S1320;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1327;
    (&_S1327)->primal_0 = _S1316;
    (&_S1327)->differential_0 = _S1323;
    Matrix<float, 3, 3>  _S1328 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1329;
    (&_S1329)->primal_0 = (*dpiscl_rot_2).primal_0;
    (&_S1329)->differential_0 = _S1328;
    s_bwd_prop_mul_0(&_S1327, &_S1329, _S1326);
    float3  _S1330 = _S1315 * _S1327.differential_0;
    float3  _S1331 = _S1310 * _S1327.differential_0;
    float _S1332 = (dpdepth_1 + 2.0f * (_S1331.x + _S1331.y + _S1331.z)) / _S1313;
    float _S1333 = _S1312 * - _S1332;
    float _S1334 = - (_S1311 * _S1332);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1335;
    (&_S1335)->primal_0 = _S1309;
    (&_S1335)->differential_0 = _S1323;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1336;
    (&_S1336)->primal_0 = _S1310;
    (&_S1336)->differential_0 = _S1323;
    s_bwd_prop_dot_0(&_S1335, &_S1336, _S1334);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1337;
    (&_S1337)->primal_0 = _S1310;
    (&_S1337)->differential_0 = _S1323;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1338;
    (&_S1338)->primal_0 = _S1310;
    (&_S1338)->differential_0 = _S1323;
    s_bwd_prop_dot_0(&_S1337, &_S1338, _S1333);
    float3  _S1339 = _S1330 + _S1336.differential_0 + _S1338.differential_0 + _S1337.differential_0;
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1340;
    (&_S1340)->primal_0 = (*dpiscl_rot_2).primal_0;
    (&_S1340)->differential_0 = _S1328;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1341;
    (&_S1341)->primal_0 = (*dpray_d_2).primal_0;
    (&_S1341)->differential_0 = _S1323;
    s_bwd_prop_mul_2(&_S1340, &_S1341, _S1339);
    float3  _S1342 = _S1327.differential_0 + _S1335.differential_0;
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1343;
    (&_S1343)->primal_0 = (*dpiscl_rot_2).primal_0;
    (&_S1343)->differential_0 = _S1328;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1344;
    (&_S1344)->primal_0 = _S1308;
    (&_S1344)->differential_0 = _S1323;
    s_bwd_prop_mul_2(&_S1343, &_S1344, _S1342);
    float3  _S1345 = - _S1344.differential_0;
    dpray_d_2->primal_0 = (*dpray_d_2).primal_0;
    dpray_d_2->differential_0 = _S1341.differential_0;
    dpray_o_2->primal_0 = (*dpray_o_2).primal_0;
    dpray_o_2->differential_0 = _S1344.differential_0;
    dprgb_1->primal_0 = (*dprgb_1).primal_0;
    dprgb_1->differential_0 = dpout_rgb_1;
    dpopacity_2->primal_0 = (*dpopacity_2).primal_0;
    dpopacity_2->differential_0 = 0.0f;
    Matrix<float, 3, 3>  _S1346 = _S1329.differential_0 + _S1340.differential_0 + _S1343.differential_0;
    dpiscl_rot_2->primal_0 = (*dpiscl_rot_2).primal_0;
    dpiscl_rot_2->differential_0 = _S1346;
    dpmean_2->primal_0 = (*dpmean_2).primal_0;
    dpmean_2->differential_0 = _S1345;
    return;
}

inline __device__ void s_bwd_evaluate_color_3dgs_normal_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1347, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1348, DiffPair_float_0 * _S1349, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1350, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1351, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1352, float3  _S1353, float _S1354, float3  _S1355)
{
    s_bwd_prop_evaluate_color_3dgs_normal_0(_S1347, _S1348, _S1349, _S1350, _S1351, _S1352, _S1353, _S1354, _S1355);
    return;
}

inline __device__ void evaluate_color_3dgs_normal_vjp(float3  mean_5, Matrix<float, 3, 3>  iscl_rot_5, float opacity_5, float3  rgb_3, float3  ray_o_5, float3  ray_d_5, float3  v_out_rgb_1, float v_depth_1, float3  v_normal_0, float3  * v_mean_2, Matrix<float, 3, 3>  * v_iscl_rot_3, float * v_opacity_2, float3  * v_rgb_1, float3  * v_ray_o_3, float3  * v_ray_d_3)
{
    float3  _S1356 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_mean_2;
    (&dp_mean_2)->primal_0 = mean_5;
    (&dp_mean_2)->differential_0 = _S1356;
    Matrix<float, 3, 3>  _S1357 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_iscl_rot_2;
    (&dp_iscl_rot_2)->primal_0 = iscl_rot_5;
    (&dp_iscl_rot_2)->differential_0 = _S1357;
    DiffPair_float_0 dp_opacity_2;
    (&dp_opacity_2)->primal_0 = opacity_5;
    (&dp_opacity_2)->differential_0 = 0.0f;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_rgb_1;
    (&dp_rgb_1)->primal_0 = rgb_3;
    (&dp_rgb_1)->differential_0 = _S1356;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_o_2;
    (&dp_ray_o_2)->primal_0 = ray_o_5;
    (&dp_ray_o_2)->differential_0 = _S1356;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_d_2;
    (&dp_ray_d_2)->primal_0 = ray_d_5;
    (&dp_ray_d_2)->differential_0 = _S1356;
    s_bwd_evaluate_color_3dgs_normal_0(&dp_mean_2, &dp_iscl_rot_2, &dp_opacity_2, &dp_rgb_1, &dp_ray_o_2, &dp_ray_d_2, v_out_rgb_1, v_depth_1, v_normal_0);
    *v_mean_2 = dp_mean_2.differential_0;
    *v_iscl_rot_3 = dp_iscl_rot_2.differential_0;
    *v_opacity_2 = dp_opacity_2.differential_0;
    *v_rgb_1 = dp_rgb_1.differential_0;
    *v_ray_o_3 = dp_ray_o_2.differential_0;
    *v_ray_d_3 = dp_ray_d_2.differential_0;
    return;
}

inline __device__ Matrix<float, 3, 3>  compute_2dgs_iscl_rot(float4  quat_7, float3  scale_6)
{
    float x_29 = quat_7.y;
    float x2_7 = x_29 * x_29;
    float y2_7 = quat_7.z * quat_7.z;
    float z2_7 = quat_7.w * quat_7.w;
    float xy_7 = quat_7.y * quat_7.z;
    float xz_7 = quat_7.y * quat_7.w;
    float yz_7 = quat_7.z * quat_7.w;
    float wx_7 = quat_7.x * quat_7.y;
    float wy_7 = quat_7.x * quat_7.z;
    float wz_7 = quat_7.x * quat_7.w;
    return mul_1(makeMatrix<float, 3, 3> ((F32_exp((- scale_6.x))), 0.0f, 0.0f, 0.0f, (F32_exp((- scale_6.y))), 0.0f, 0.0f, 0.0f, 1.0f), transpose_0(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_7 + z2_7), 2.0f * (xy_7 + wz_7), 2.0f * (xz_7 - wy_7), 2.0f * (xy_7 - wz_7), 1.0f - 2.0f * (x2_7 + z2_7), 2.0f * (yz_7 + wx_7), 2.0f * (xz_7 + wy_7), 2.0f * (yz_7 - wx_7), 1.0f - 2.0f * (x2_7 + y2_7)))));
}

inline __device__ void s_bwd_prop_compute_2dgs_iscl_rot_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * dpquat_1, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpscale_1, Matrix<float, 3, 3>  _s_dOut_4)
{
    float _S1358 = (*dpquat_1).primal_0.y;
    float x2_8 = _S1358 * _S1358;
    float y2_8 = (*dpquat_1).primal_0.z * (*dpquat_1).primal_0.z;
    float z2_8 = (*dpquat_1).primal_0.w * (*dpquat_1).primal_0.w;
    float xy_8 = (*dpquat_1).primal_0.y * (*dpquat_1).primal_0.z;
    float xz_8 = (*dpquat_1).primal_0.y * (*dpquat_1).primal_0.w;
    float yz_8 = (*dpquat_1).primal_0.z * (*dpquat_1).primal_0.w;
    float wx_8 = (*dpquat_1).primal_0.x * (*dpquat_1).primal_0.y;
    float wy_8 = (*dpquat_1).primal_0.x * (*dpquat_1).primal_0.z;
    float wz_8 = (*dpquat_1).primal_0.x * (*dpquat_1).primal_0.w;
    float _S1359 = - (*dpscale_1).primal_0.x;
    float _S1360 = - (*dpscale_1).primal_0.y;
    Matrix<float, 3, 3>  _S1361 = transpose_0(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_8 + z2_8), 2.0f * (xy_8 + wz_8), 2.0f * (xz_8 - wy_8), 2.0f * (xy_8 - wz_8), 1.0f - 2.0f * (x2_8 + z2_8), 2.0f * (yz_8 + wx_8), 2.0f * (xz_8 + wy_8), 2.0f * (yz_8 - wx_8), 1.0f - 2.0f * (x2_8 + y2_8))));
    Matrix<float, 3, 3>  _S1362 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1363;
    (&_S1363)->primal_0 = makeMatrix<float, 3, 3> (s_primal_ctx_exp_1(_S1359), 0.0f, 0.0f, 0.0f, s_primal_ctx_exp_1(_S1360), 0.0f, 0.0f, 0.0f, 1.0f);
    (&_S1363)->differential_0 = _S1362;
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1364;
    (&_S1364)->primal_0 = _S1361;
    (&_S1364)->differential_0 = _S1362;
    s_bwd_prop_mul_1(&_S1363, &_S1364, _s_dOut_4);
    Matrix<float, 3, 3>  _S1365 = transpose_0(_S1364.differential_0);
    DiffPair_float_0 _S1366;
    (&_S1366)->primal_0 = _S1360;
    (&_S1366)->differential_0 = 0.0f;
    s_bwd_prop_exp_1(&_S1366, _S1363.differential_0.rows[int(1)].y);
    float _S1367 = - _S1366.differential_0;
    DiffPair_float_0 _S1368;
    (&_S1368)->primal_0 = _S1359;
    (&_S1368)->differential_0 = 0.0f;
    s_bwd_prop_exp_1(&_S1368, _S1363.differential_0.rows[int(0)].x);
    Matrix<float, 3, 3>  _S1369 = transpose_0(_S1365);
    float _S1370 = 2.0f * - _S1369.rows[int(2)].z;
    float _S1371 = 2.0f * _S1369.rows[int(2)].y;
    float _S1372 = 2.0f * _S1369.rows[int(2)].x;
    float _S1373 = 2.0f * _S1369.rows[int(1)].z;
    float _S1374 = 2.0f * - _S1369.rows[int(1)].y;
    float _S1375 = 2.0f * _S1369.rows[int(1)].x;
    float _S1376 = 2.0f * _S1369.rows[int(0)].z;
    float _S1377 = 2.0f * _S1369.rows[int(0)].y;
    float _S1378 = 2.0f * - _S1369.rows[int(0)].x;
    float _S1379 = - _S1375 + _S1377;
    float _S1380 = _S1372 + - _S1376;
    float _S1381 = - _S1371 + _S1373;
    float _S1382 = _S1371 + _S1373;
    float _S1383 = _S1372 + _S1376;
    float _S1384 = _S1375 + _S1377;
    float _S1385 = (*dpquat_1).primal_0.w * (_S1374 + _S1378);
    float _S1386 = (*dpquat_1).primal_0.z * (_S1370 + _S1378);
    float _S1387 = (*dpquat_1).primal_0.y * (_S1370 + _S1374);
    float _S1388 = (*dpquat_1).primal_0.x * _S1379 + (*dpquat_1).primal_0.z * _S1382 + (*dpquat_1).primal_0.y * _S1383 + _S1385 + _S1385;
    float _S1389 = (*dpquat_1).primal_0.x * _S1380 + (*dpquat_1).primal_0.w * _S1382 + (*dpquat_1).primal_0.y * _S1384 + _S1386 + _S1386;
    float _S1390 = (*dpquat_1).primal_0.x * _S1381 + (*dpquat_1).primal_0.w * _S1383 + (*dpquat_1).primal_0.z * _S1384 + _S1387 + _S1387;
    float _S1391 = (*dpquat_1).primal_0.w * _S1379 + (*dpquat_1).primal_0.z * _S1380 + (*dpquat_1).primal_0.y * _S1381;
    float3  _S1392 = make_float3 (- _S1368.differential_0, _S1367, 0.0f);
    dpscale_1->primal_0 = (*dpscale_1).primal_0;
    dpscale_1->differential_0 = _S1392;
    float4  _S1393 = make_float4 (0.0f);
    *&((&_S1393)->w) = _S1388;
    *&((&_S1393)->z) = _S1389;
    *&((&_S1393)->y) = _S1390;
    *&((&_S1393)->x) = _S1391;
    dpquat_1->primal_0 = (*dpquat_1).primal_0;
    dpquat_1->differential_0 = _S1393;
    return;
}

inline __device__ void s_bwd_compute_2dgs_iscl_rot_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * _S1394, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1395, Matrix<float, 3, 3>  _S1396)
{
    s_bwd_prop_compute_2dgs_iscl_rot_0(_S1394, _S1395, _S1396);
    return;
}

inline __device__ void compute_2dgs_iscl_rot_vjp(float4  quat_8, float3  scale_7, Matrix<float, 3, 3>  v_iscl_rot_4, float4  * v_quat_1, float3  * v_scale_1)
{
    float4  _S1397 = make_float4 (0.0f);
    DiffPair_vectorx3Cfloatx2C4x3E_0 dp_quat_1;
    (&dp_quat_1)->primal_0 = quat_8;
    (&dp_quat_1)->differential_0 = _S1397;
    float3  _S1398 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_scale_1;
    (&dp_scale_1)->primal_0 = scale_7;
    (&dp_scale_1)->differential_0 = _S1398;
    s_bwd_compute_2dgs_iscl_rot_0(&dp_quat_1, &dp_scale_1, v_iscl_rot_4);
    *v_quat_1 = dp_quat_1.differential_0;
    *v_scale_1 = dp_scale_1.differential_0;
    return;
}

inline __device__ float evaluate_alpha_2dgs(float3  mean_6, Matrix<float, 3, 3>  iscl_rot_6, float opacity_6, float3  ray_o_6, float3  ray_d_6)
{
    SurfelHit_0 h_0;
    float3  gro_1 = mul_2(iscl_rot_6, ray_o_6 - mean_6);
    float3  grd_3 = mul_2(iscl_rot_6, ray_d_6);
    float _S1399 = grd_3.z;
    if((_S1399 * _S1399) > (9.99999997475242708e-07f * dot_1(ray_d_6, ray_d_6)))
    {
        float _S1400 = - gro_1.z / _S1399;
        (&h_0)->t_hit_0 = _S1400;
        float2  uv_34 = float2 {gro_1.x, gro_1.y} + make_float2 (_S1400) * float2 {grd_3.x, grd_3.y};
        (&h_0)->g_0 = (F32_exp((-0.5f * dot_0(uv_34, uv_34))));
    }
    else
    {
        (&h_0)->t_hit_0 = 0.0f;
        (&h_0)->g_0 = 0.0f;
    }
    SurfelHit_0 _S1401 = h_0;
    return opacity_6 * _S1401.g_0;
}

inline __device__ float evaluate_2dgs(float3  mean_7, Matrix<float, 3, 3>  iscl_rot_7, float opacity_7, float3  rgb_4, float3  ray_o_7, float3  ray_d_7, float3  * out_rgb_2, float * depth_2, float3  * normal_1)
{
    *out_rgb_2 = rgb_4;
    SurfelHit_0 h_1;
    float3  gro_2 = mul_2(iscl_rot_7, ray_o_7 - mean_7);
    float3  grd_4 = mul_2(iscl_rot_7, ray_d_7);
    float _S1402 = grd_4.z;
    if((_S1402 * _S1402) > (9.99999997475242708e-07f * dot_1(ray_d_7, ray_d_7)))
    {
        float _S1403 = - gro_2.z / _S1402;
        (&h_1)->t_hit_0 = _S1403;
        float2  uv_35 = float2 {gro_2.x, gro_2.y} + make_float2 (_S1403) * float2 {grd_4.x, grd_4.y};
        (&h_1)->g_0 = (F32_exp((-0.5f * dot_0(uv_35, uv_35))));
    }
    else
    {
        (&h_1)->t_hit_0 = 0.0f;
        (&h_1)->g_0 = 0.0f;
    }
    SurfelHit_0 _S1404 = h_1;
    *depth_2 = _S1404.t_hit_0;
    float3  n_4 = make_float3 (iscl_rot_7.rows[int(2)].x, iscl_rot_7.rows[int(2)].y, iscl_rot_7.rows[int(2)].z);
    float3  _S1405;
    if((dot_1(n_4, ray_d_7)) > 0.0f)
    {
        _S1405 = - n_4;
    }
    else
    {
        _S1405 = n_4;
    }
    *normal_1 = _S1405;
    return opacity_7 * _S1404.g_0;
}

inline __device__ void evaluate_color_2dgs(float3  mean_8, Matrix<float, 3, 3>  iscl_rot_8, float opacity_8, float3  rgb_5, float3  ray_o_8, float3  ray_d_8, float3  * out_rgb_3, float * depth_3, float3  * normal_2)
{
    float _S1406 = evaluate_2dgs(mean_8, iscl_rot_8, opacity_8, rgb_5, ray_o_8, ray_d_8, out_rgb_3, depth_3, normal_2);
    return;
}

inline __device__ float s_primal_ctx_dot_1(float2  _S1407, float2  _S1408)
{
    return dot_0(_S1407, _S1408);
}

inline __device__ void s_bwd_prop_dot_1(DiffPair_vectorx3Cfloatx2C2x3E_0 * _S1409, DiffPair_vectorx3Cfloatx2C2x3E_0 * _S1410, float _S1411)
{
    _d_dot_0(_S1409, _S1410, _S1411);
    return;
}

inline __device__ void s_bwd_prop_evaluate_2dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpmean_3, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * dpiscl_rot_3, DiffPair_float_0 * dpopacity_3, DiffPair_vectorx3Cfloatx2C3x3E_0 * dprgb_2, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_o_3, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpray_d_3, float3  dpout_rgb_2, float dpdepth_2, float3  dpnormal_1, float _s_dOut_5)
{
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1412 = *dpiscl_rot_3;
    DiffPair_float_0 _S1413 = *dpopacity_3;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1414 = *dpray_d_3;
    float2  _S1415 = make_float2 (0.0f);
    float3  _S1416 = (*dpray_o_3).primal_0 - (*dpmean_3).primal_0;
    float3  _S1417 = s_primal_ctx_mul_0((*dpiscl_rot_3).primal_0, _S1416);
    float3  _S1418 = s_primal_ctx_mul_0((*dpiscl_rot_3).primal_0, (*dpray_d_3).primal_0);
    float _S1419 = _S1418.z;
    float _S1420 = _S1419 * _S1419;
    bool _S1421 = _S1420 > (9.99999997475242708e-07f * s_primal_ctx_dot_0((*dpray_d_3).primal_0, (*dpray_d_3).primal_0));
    SurfelHit_0 h_2;
    float _S1422;
    float _S1423;
    float _S1424;
    float2  _S1425;
    float2  _S1426;
    float2  _S1427;
    if(_S1421)
    {
        float _S1428 = - _S1417.z;
        float _S1429 = _S1428 / _S1419;
        float2  _S1430 = make_float2 (_S1429);
        float2  _S1431 = float2 {_S1418.x, _S1418.y};
        float2  uv_36 = float2 {_S1417.x, _S1417.y} + make_float2 (_S1429) * _S1431;
        float _S1432 = -0.5f * s_primal_ctx_dot_1(uv_36, uv_36);
        (&h_2)->g_0 = s_primal_ctx_exp_1(_S1432);
        (&h_2)->t_hit_0 = _S1429;
        _S1422 = _S1432;
        _S1425 = uv_36;
        _S1426 = _S1430;
        _S1427 = _S1431;
        _S1423 = _S1420;
        _S1424 = _S1428;
    }
    else
    {
        (&h_2)->g_0 = 0.0f;
        (&h_2)->t_hit_0 = 0.0f;
        _S1422 = 0.0f;
        _S1425 = _S1415;
        _S1426 = _S1415;
        _S1427 = _S1415;
        _S1423 = 0.0f;
        _S1424 = 0.0f;
    }
    float3  n_5 = make_float3 (_S1412.primal_0.rows[int(2)].x, _S1412.primal_0.rows[int(2)].y, _S1412.primal_0.rows[int(2)].z);
    bool _S1433 = (s_primal_ctx_dot_0(n_5, _S1414.primal_0)) > 0.0f;
    float3  _S1434 = make_float3 (0.0f);
    SurfelHit_0 _S1435 = SurfelHit_x24_syn_dzero_0();
    float _S1436 = _S1413.primal_0 * _s_dOut_5;
    float _S1437 = h_2.g_0 * _s_dOut_5;
    SurfelHit_0 _S1438 = _S1435;
    (&_S1438)->g_0 = _S1436;
    SurfelHit_0 _S1439 = _S1435;
    SurfelHit_0 _S1440 = _S1438;
    SurfelHit_0 _S1441 = SurfelHit_x24_syn_dadd_0(&_S1439, &_S1440);
    float3  _S1442;
    if(_S1433)
    {
        _S1442 = - dpnormal_1;
    }
    else
    {
        _S1442 = dpnormal_1;
    }
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1443;
    (&_S1443)->primal_0 = n_5;
    (&_S1443)->differential_0 = _S1434;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1444;
    (&_S1444)->primal_0 = _S1414.primal_0;
    (&_S1444)->differential_0 = _S1434;
    s_bwd_prop_dot_0(&_S1443, &_S1444, 0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1445 = _S1444;
    float3  _S1446 = _S1443.differential_0 + _S1442;
    float3  _S1447 = _S1434;
    *&((&_S1447)->z) = _S1446.z;
    *&((&_S1447)->y) = _S1446.y;
    *&((&_S1447)->x) = _S1446.x;
    Matrix<float, 3, 3>  _S1448 = makeMatrix<float, 3, 3> (0.0f);
    Matrix<float, 3, 3>  _S1449 = _S1448;
    _S1449[int(2)] = _S1447;
    Matrix<float, 3, 3>  _S1450 = _S1449;
    SurfelHit_0 _S1451 = _S1435;
    (&_S1451)->t_hit_0 = dpdepth_2;
    SurfelHit_0 _S1452 = _S1441;
    SurfelHit_0 _S1453 = _S1451;
    SurfelHit_0 _S1454 = SurfelHit_x24_syn_dadd_0(&_S1452, &_S1453);
    float3  _S1455;
    if(_S1421)
    {
        DiffPair_float_0 _S1456;
        (&_S1456)->primal_0 = _S1422;
        (&_S1456)->differential_0 = 0.0f;
        s_bwd_prop_exp_1(&_S1456, _S1454.g_0);
        float _S1457 = -0.5f * _S1456.differential_0;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S1458;
        (&_S1458)->primal_0 = _S1425;
        (&_S1458)->differential_0 = _S1415;
        DiffPair_vectorx3Cfloatx2C2x3E_0 _S1459;
        (&_S1459)->primal_0 = _S1425;
        (&_S1459)->differential_0 = _S1415;
        s_bwd_prop_dot_1(&_S1458, &_S1459, _S1457);
        float2  _S1460 = _S1459.differential_0 + _S1458.differential_0;
        float2  _S1461 = _S1426 * _S1460;
        float2  _S1462 = _S1427 * _S1460;
        float _S1463 = (_S1454.t_hit_0 + _S1462.x + _S1462.y) / _S1423;
        float3  _S1464 = make_float3 (_S1460.x, _S1460.y, - (_S1419 * _S1463));
        float3  _S1465 = make_float3 (_S1461.x, _S1461.y, 0.0f);
        _S1422 = _S1424 * - _S1463;
        _S1442 = _S1465;
        _S1455 = _S1464;
    }
    else
    {
        _S1422 = 0.0f;
        _S1442 = _S1434;
        _S1455 = _S1434;
    }
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1466;
    (&_S1466)->primal_0 = _S1414.primal_0;
    (&_S1466)->differential_0 = _S1434;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1467;
    (&_S1467)->primal_0 = _S1414.primal_0;
    (&_S1467)->differential_0 = _S1434;
    s_bwd_prop_dot_0(&_S1466, &_S1467, 0.0f);
    float3  _S1468 = _S1442 + make_float3 (0.0f, 0.0f, _S1422);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1469;
    (&_S1469)->primal_0 = _S1412.primal_0;
    (&_S1469)->differential_0 = _S1448;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1470;
    (&_S1470)->primal_0 = _S1414.primal_0;
    (&_S1470)->differential_0 = _S1434;
    s_bwd_prop_mul_2(&_S1469, &_S1470, _S1468);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1471;
    (&_S1471)->primal_0 = _S1412.primal_0;
    (&_S1471)->differential_0 = _S1448;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1472;
    (&_S1472)->primal_0 = _S1416;
    (&_S1472)->differential_0 = _S1434;
    s_bwd_prop_mul_2(&_S1471, &_S1472, _S1455);
    float3  _S1473 = - _S1472.differential_0;
    float3  _S1474 = _S1467.differential_0 + _S1466.differential_0 + _S1470.differential_0 + _S1445.differential_0;
    dpray_d_3->primal_0 = (*dpray_d_3).primal_0;
    dpray_d_3->differential_0 = _S1474;
    dpray_o_3->primal_0 = (*dpray_o_3).primal_0;
    dpray_o_3->differential_0 = _S1472.differential_0;
    dprgb_2->primal_0 = (*dprgb_2).primal_0;
    dprgb_2->differential_0 = dpout_rgb_2;
    dpopacity_3->primal_0 = (*dpopacity_3).primal_0;
    dpopacity_3->differential_0 = _S1437;
    Matrix<float, 3, 3>  _S1475 = _S1469.differential_0 + _S1471.differential_0 + _S1450;
    dpiscl_rot_3->primal_0 = (*dpiscl_rot_3).primal_0;
    dpiscl_rot_3->differential_0 = _S1475;
    dpmean_3->primal_0 = (*dpmean_3).primal_0;
    dpmean_3->differential_0 = _S1473;
    return;
}

inline __device__ void s_bwd_evaluate_2dgs_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1476, DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 * _S1477, DiffPair_float_0 * _S1478, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1479, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1480, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1481, float3  _S1482, float _S1483, float3  _S1484, float _S1485)
{
    s_bwd_prop_evaluate_2dgs_0(_S1476, _S1477, _S1478, _S1479, _S1480, _S1481, _S1482, _S1483, _S1484, _S1485);
    return;
}

inline __device__ void evaluate_2dgs_vjp(float3  mean_9, Matrix<float, 3, 3>  iscl_rot_9, float opacity_9, float3  rgb_6, float3  ray_o_9, float3  ray_d_9, float v_alpha_1, float3  v_out_rgb_2, float v_depth_2, float3  v_normal_1, float3  * v_mean_3, Matrix<float, 3, 3>  * v_iscl_rot_5, float * v_opacity_3, float3  * v_rgb_2, float3  * v_ray_o_4, float3  * v_ray_d_4)
{
    float3  _S1486 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_mean_3;
    (&dp_mean_3)->primal_0 = mean_9;
    (&dp_mean_3)->differential_0 = _S1486;
    Matrix<float, 3, 3>  _S1487 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 dp_iscl_rot_3;
    (&dp_iscl_rot_3)->primal_0 = iscl_rot_9;
    (&dp_iscl_rot_3)->differential_0 = _S1487;
    DiffPair_float_0 dp_opacity_3;
    (&dp_opacity_3)->primal_0 = opacity_9;
    (&dp_opacity_3)->differential_0 = 0.0f;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_rgb_2;
    (&dp_rgb_2)->primal_0 = rgb_6;
    (&dp_rgb_2)->differential_0 = _S1486;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_o_3;
    (&dp_ray_o_3)->primal_0 = ray_o_9;
    (&dp_ray_o_3)->differential_0 = _S1486;
    DiffPair_vectorx3Cfloatx2C3x3E_0 dp_ray_d_3;
    (&dp_ray_d_3)->primal_0 = ray_d_9;
    (&dp_ray_d_3)->differential_0 = _S1486;
    s_bwd_evaluate_2dgs_0(&dp_mean_3, &dp_iscl_rot_3, &dp_opacity_3, &dp_rgb_2, &dp_ray_o_3, &dp_ray_d_3, v_out_rgb_2, v_depth_2, v_normal_1, v_alpha_1);
    *v_mean_3 = dp_mean_3.differential_0;
    *v_iscl_rot_5 = dp_iscl_rot_3.differential_0;
    *v_opacity_3 = dp_opacity_3.differential_0;
    *v_rgb_2 = dp_rgb_2.differential_0;
    *v_ray_o_4 = dp_ray_o_3.differential_0;
    *v_ray_d_4 = dp_ray_d_3.differential_0;
    return;
}

inline __device__ uint stochastic_hash(uint pixel_0, uint splat_0, uint frame_0)
{
    uint state_0 = frame_0 * 747796405U + 2891336453U;
    uint word_0 = ((state_0 >> ((state_0 >> 28U) + 4U)) ^ state_0) * 277803737U;
    uint state_1 = (splat_0 ^ ((word_0 >> 22U) ^ word_0)) * 747796405U + 2891336453U;
    uint word_1 = ((state_1 >> ((state_1 >> 28U) + 4U)) ^ state_1) * 277803737U;
    uint state_2 = (pixel_0 ^ ((word_1 >> 22U) ^ word_1)) * 747796405U + 2891336453U;
    uint word_2 = ((state_2 >> ((state_2 >> 28U) + 4U)) ^ state_2) * 277803737U;
    return (word_2 >> 22U) ^ word_2;
}

inline __device__ float stochastic_uniform(uint h_3, uint sample_0)
{
    uint state_3 = (h_3 + sample_0) * 747796405U + 2891336453U;
    uint word_3 = ((state_3 >> ((state_3 >> 28U) + 4U)) ^ state_3) * 277803737U;
    return float(((word_3 >> 22U) ^ word_3) >> 8U) * 5.9604644775390625e-08f;
}

inline __device__ void _d_max_vector_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpx_12, DiffPair_vectorx3Cfloatx2C3x3E_0 * dpy_5, float3  dOut_12)
{
    DiffPair_float_0 left_dp_0;
    (&left_dp_0)->primal_0 = (*dpx_12).primal_0.x;
    (&left_dp_0)->differential_0 = 0.0f;
    DiffPair_float_0 right_dp_0;
    (&right_dp_0)->primal_0 = (*dpy_5).primal_0.x;
    (&right_dp_0)->differential_0 = 0.0f;
    _d_max_0(&left_dp_0, &right_dp_0, dOut_12.x);
    float3  left_d_result_3;
    *&((&left_d_result_3)->x) = left_dp_0.differential_0;
    float3  right_d_result_3;
    *&((&right_d_result_3)->x) = right_dp_0.differential_0;
    DiffPair_float_0 left_dp_1;
    (&left_dp_1)->primal_0 = (*dpx_12).primal_0.y;
    (&left_dp_1)->differential_0 = 0.0f;
    DiffPair_float_0 right_dp_1;
    (&right_dp_1)->primal_0 = (*dpy_5).primal_0.y;
    (&right_dp_1)->differential_0 = 0.0f;
    _d_max_0(&left_dp_1, &right_dp_1, dOut_12.y);
    *&((&left_d_result_3)->y) = left_dp_1.differential_0;
    *&((&right_d_result_3)->y) = right_dp_1.differential_0;
    DiffPair_float_0 left_dp_2;
    (&left_dp_2)->primal_0 = (*dpx_12).primal_0.z;
    (&left_dp_2)->differential_0 = 0.0f;
    DiffPair_float_0 right_dp_2;
    (&right_dp_2)->primal_0 = (*dpy_5).primal_0.z;
    (&right_dp_2)->differential_0 = 0.0f;
    _d_max_0(&left_dp_2, &right_dp_2, dOut_12.z);
    *&((&left_d_result_3)->z) = left_dp_2.differential_0;
    *&((&right_d_result_3)->z) = right_dp_2.differential_0;
    dpx_12->primal_0 = (*dpx_12).primal_0;
    dpx_12->differential_0 = left_d_result_3;
    dpy_5->primal_0 = (*dpy_5).primal_0;
    dpy_5->differential_0 = right_d_result_3;
    return;
}

inline __device__ float3  max_0(float3  x_30, float3  y_3)
{
    float3  result_14;
    int i_9 = int(0);
    for(;;)
    {
        if(i_9 < int(3))
        {
        }
        else
        {
            break;
        }
        *_slang_vector_get_element_ptr(&result_14, i_9) = (F32_max((_slang_vector_get_element(x_30, i_9)), (_slang_vector_get_element(y_3, i_9))));
        i_9 = i_9 + int(1);
    }
    return result_14;
}

struct FootprintDisc_0
{
    float3  c0_0;
    float3  a_1;
    float3  b_1;
    bool inside_0;
};

inline __device__ bool footprint_planar_cov(float3  mean_10, float4  quat_9, float3  log_scale_0, float opacity_10, Matrix<float, 3, 3>  R_5, float3  t_2, float4  intrins_26, bool surfel_0, int planar_0, float2  * centre_0, float3  * cov_0)
{
    bool ok_3;
    if(planar_0 == int(2))
    {
        float3  scale_8 = exp_0(log_scale_0);
        if(surfel_0)
        {
            *&((&scale_8)->z) = 0.0f;
        }
        float4  _S1488 = normalize_1(quat_9);
        float x_31 = _S1488.y;
        float x2_9 = x_31 * x_31;
        float y2_9 = _S1488.z * _S1488.z;
        float z2_9 = _S1488.w * _S1488.w;
        float xy_9 = _S1488.y * _S1488.z;
        float xz_9 = _S1488.y * _S1488.w;
        float yz_9 = _S1488.z * _S1488.w;
        float wx_9 = _S1488.x * _S1488.y;
        float wy_9 = _S1488.x * _S1488.z;
        float wz_9 = _S1488.x * _S1488.w;
        Matrix<float, 3, 3>  M_3 = mul_1(transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_9 + z2_9), 2.0f * (xy_9 + wz_9), 2.0f * (xz_9 - wy_9), 2.0f * (xy_9 - wz_9), 1.0f - 2.0f * (x2_9 + z2_9), 2.0f * (yz_9 + wx_9), 2.0f * (xz_9 + wy_9), 2.0f * (yz_9 - wx_9), 1.0f - 2.0f * (x2_9 + y2_9))), makeMatrix<float, 3, 3> (scale_8.x, 0.0f, 0.0f, 0.0f, scale_8.y, 0.0f, 0.0f, 0.0f, scale_8.z));
        Matrix<float, 3, 3>  covar_c_0 = mul_1(mul_1(R_5, mul_1(M_3, transpose_0(M_3))), transpose_0(R_5));
        float3  mean_c_0 = mul_2(R_5, mean_10) + t_2;
        float r2_4 = 2.0f * (F32_log((opacity_10 / 0.00392156885936856f)));
        float fx_10 = intrins_26.x;
        float fy_10 = intrins_26.y;
        *centre_0 = make_float2 (fx_10 * mean_c_0.x + intrins_26.z, fy_10 * mean_c_0.y + intrins_26.w);
        *cov_0 = make_float3 (r2_4) * make_float3 (fx_10 * fx_10 * covar_c_0.rows[int(0)].x, fx_10 * fy_10 * covar_c_0.rows[int(0)].y, fy_10 * fy_10 * covar_c_0.rows[int(1)].y);
        ok_3 = true;
    }
    else
    {
        FootprintDisc_0 _S1489;
        for(;;)
        {
            float4  _S1490 = normalize_1(quat_9);
            float x_32 = _S1490.y;
            float x2_10 = x_32 * x_32;
            float y2_10 = _S1490.z * _S1490.z;
            float z2_10 = _S1490.w * _S1490.w;
            float xy_10 = _S1490.y * _S1490.z;
            float xz_10 = _S1490.y * _S1490.w;
            float yz_10 = _S1490.z * _S1490.w;
            float wx_10 = _S1490.x * _S1490.y;
            float wy_10 = _S1490.x * _S1490.z;
            float wz_10 = _S1490.x * _S1490.w;
            Matrix<float, 3, 3>  axes_0 = transpose_0(mul_1(R_5, transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_10 + z2_10), 2.0f * (xy_10 + wz_10), 2.0f * (xz_10 - wy_10), 2.0f * (xy_10 - wz_10), 1.0f - 2.0f * (x2_10 + z2_10), 2.0f * (yz_10 + wx_10), 2.0f * (xz_10 + wy_10), 2.0f * (yz_10 - wx_10), 1.0f - 2.0f * (x2_10 + y2_10)))));
            float3  _S1491 = mul_2(R_5, mean_10) + t_2;
            float3  _S1492 = exp_0(log_scale_0);
            float _S1493 = 2.0f * (F32_log((opacity_10 / 0.00392156885936856f)));
            for(;;)
            {
                FootprintDisc_0 d_0;
                (&d_0)->inside_0 = false;
                if(surfel_0)
                {
                    float r_86 = (F32_sqrt((_S1493)));
                    (&d_0)->c0_0 = _S1491;
                    (&d_0)->a_1 = make_float3 (r_86 * _S1492.x) * axes_0.rows[int(0)];
                    (&d_0)->b_1 = make_float3 (r_86 * _S1492.y) * axes_0.rows[int(1)];
                    _S1489 = d_0;
                    break;
                }
                float3  _S1494 = max_0(_S1492, make_float3 (0.00100000004749745f * (F32_max((_S1492.x), ((F32_max((_S1492.y), (_S1492.z))))))));
                float3  h_4 = mul_2(axes_0, _S1491) / _S1494;
                float hh_0 = dot_1(h_4, h_4);
                if(!(hh_0 > (1.0010000467300415f * _S1493)))
                {
                    (&d_0)->inside_0 = true;
                    (&d_0)->c0_0 = _S1491;
                    float3  _S1495 = make_float3 (0.0f);
                    (&d_0)->a_1 = _S1495;
                    (&d_0)->b_1 = _S1495;
                    _S1489 = d_0;
                    break;
                }
                float _S1496 = 1.0f - _S1493 / hh_0;
                float rho_0 = (F32_sqrt((_S1493 * _S1496)));
                float3  h_5 = h_4 * make_float3 ((F32_rsqrt((hh_0))));
                float _S1497 = h_5.z;
                float sg_0;
                if(_S1497 >= 0.0f)
                {
                    sg_0 = 1.0f;
                }
                else
                {
                    sg_0 = -1.0f;
                }
                float p_0 = -1.0f / (sg_0 + _S1497);
                float _S1498 = h_5.x;
                float _S1499 = h_5.y;
                float o_0 = _S1498 * _S1499 * p_0;
                float3  _S1500 = make_float3 (rho_0) * _S1494;
                float3  u1_0 = _S1500 * make_float3 (1.0f + sg_0 * _S1498 * _S1498 * p_0, sg_0 * o_0, - sg_0 * _S1498);
                float3  u2_0 = _S1500 * make_float3 (o_0, sg_0 + _S1499 * _S1499 * p_0, - _S1499);
                (&d_0)->c0_0 = _S1491 * make_float3 (_S1496);
                (&d_0)->a_1 = mul_3(u1_0, axes_0);
                (&d_0)->b_1 = mul_3(u2_0, axes_0);
                _S1489 = d_0;
                break;
            }
            break;
        }
        for(;;)
        {
            *centre_0 = make_float2 (0.0f);
            *cov_0 = make_float3 (0.0f);
            FootprintDisc_0 _S1501 = _S1489;
            float _S1502 = _S1489.c0_0.z;
            FootprintDisc_0 _S1503 = _S1489;
            float _S1504 = _S1489.a_1.z;
            FootprintDisc_0 _S1505 = _S1489;
            float _S1506 = _S1489.b_1.z;
            float den_0 = _S1502 * _S1502 - _S1504 * _S1504 - _S1506 * _S1506;
            if(_S1489.inside_0)
            {
                ok_3 = true;
            }
            else
            {
                if(_S1502 > 0.0f)
                {
                    ok_3 = den_0 > (9.99999997475242708e-07f * _S1502 * _S1502);
                }
                else
                {
                    ok_3 = false;
                }
                ok_3 = !ok_3;
            }
            if(ok_3)
            {
                break;
            }
            float inv_0 = 1.0f / den_0;
            float _S1507 = _S1501.c0_0.x;
            float _S1508 = _S1503.a_1.x;
            float _S1509 = _S1505.b_1.x;
            float _S1510 = _S1501.c0_0.y;
            float _S1511 = _S1503.a_1.y;
            float _S1512 = _S1505.b_1.y;
            float2  ctr_0 = make_float2 (_S1507 * _S1502 - _S1508 * _S1504 - _S1509 * _S1506, _S1510 * _S1502 - _S1511 * _S1504 - _S1512 * _S1506) * make_float2 (inv_0);
            float ab_x_0 = _S1508 * _S1506 - _S1504 * _S1509;
            float ab_y_0 = _S1511 * _S1506 - _S1504 * _S1512;
            float ca_x_0 = _S1507 * _S1504 - _S1502 * _S1508;
            float cb_x_0 = _S1507 * _S1506 - _S1502 * _S1509;
            float ca_y_0 = _S1510 * _S1504 - _S1502 * _S1511;
            float cb_y_0 = _S1510 * _S1506 - _S1502 * _S1512;
            float fx_11 = intrins_26.x;
            float fy_11 = intrins_26.y;
            *centre_0 = make_float2 (fx_11 * ctr_0.x + intrins_26.z, fy_11 * ctr_0.y + intrins_26.w);
            *cov_0 = make_float3 (fx_11 * fx_11 * (F32_max((ca_x_0 * ca_x_0 + cb_x_0 * cb_x_0 - ab_x_0 * ab_x_0), (0.0f))) * inv_0 * inv_0, fx_11 * fy_11 * (ca_x_0 * ca_y_0 + cb_x_0 * cb_y_0 - ab_x_0 * ab_y_0) * inv_0 * inv_0, fy_11 * fy_11 * (F32_max((ca_y_0 * ca_y_0 + cb_y_0 * cb_y_0 - ab_y_0 * ab_y_0), (0.0f))) * inv_0 * inv_0);
            break;
        }
        ok_3 = !ok_3;
    }
    *&(cov_0->x) = *&(cov_0->x) + 0.00999999977648258f;
    *&(cov_0->z) = *&(cov_0->z) + 0.00999999977648258f;
    return ok_3;
}

struct FootprintRay_0
{
    float3  c_3;
    float3  w_0;
    float f_0;
};

inline __device__ int footprint_rays_coverage(float3  mean_11, Matrix<float, 3, 3>  M_4, float opacity_11, bool surfel_1, float3  o_1, float3  d0_0, float3  d1_0, float3  d2_0, float3  d3_0)
{
    int _S1513;
    for(;;)
    {
        bool _S1514;
        if((dot_1(d0_0, d0_0)) == 0.0f)
        {
            _S1514 = true;
        }
        else
        {
            _S1514 = (dot_1(d1_0, d1_0)) == 0.0f;
        }
        if(_S1514)
        {
            _S1514 = true;
        }
        else
        {
            _S1514 = (dot_1(d2_0, d2_0)) == 0.0f;
        }
        if(_S1514)
        {
            _S1514 = true;
        }
        else
        {
            _S1514 = (dot_1(d3_0, d3_0)) == 0.0f;
        }
        if(_S1514)
        {
            _S1513 = int(1);
            break;
        }
        float3  g_1 = mul_2(M_4, o_1 - mean_11);
        float3  e0_0 = mul_2(M_4, d0_0);
        float3  e1_0 = mul_2(M_4, d1_0);
        float3  e2_0 = mul_2(M_4, d2_0);
        float3  e3_0 = mul_2(M_4, d3_0);
        float r2_5 = 2.0f * (F32_log((opacity_11 / 0.00392156885936856f)));
        float3  _S1515 = e0_0 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e0_0, e0_0)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_15;
        if(surfel_1)
        {
            float _S1516 = _S1515.z;
            float _S1517 = g_1.z;
            (&k_15)->c_3 = make_float3 (g_1.x * _S1516 - _S1517 * _S1515.x, g_1.y * _S1516 - _S1517 * _S1515.y, 0.0f);
            (&k_15)->w_0 = make_float3 (_S1516, 0.0f, 0.0f);
            (&k_15)->f_0 = - _S1517 * _S1516;
        }
        else
        {
            (&k_15)->c_3 = cross_0(g_1, _S1515);
            (&k_15)->w_0 = _S1515;
            (&k_15)->f_0 = - dot_1(g_1, _S1515);
        }
        FootprintRay_0 _S1518 = k_15;
        float3  _S1519 = e1_0 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e1_0, e1_0)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_16;
        if(surfel_1)
        {
            float _S1520 = _S1519.z;
            float _S1521 = g_1.z;
            (&k_16)->c_3 = make_float3 (g_1.x * _S1520 - _S1521 * _S1519.x, g_1.y * _S1520 - _S1521 * _S1519.y, 0.0f);
            (&k_16)->w_0 = make_float3 (_S1520, 0.0f, 0.0f);
            (&k_16)->f_0 = - _S1521 * _S1520;
        }
        else
        {
            (&k_16)->c_3 = cross_0(g_1, _S1519);
            (&k_16)->w_0 = _S1519;
            (&k_16)->f_0 = - dot_1(g_1, _S1519);
        }
        FootprintRay_0 _S1522 = k_16;
        float3  _S1523 = e2_0 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e2_0, e2_0)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_17;
        if(surfel_1)
        {
            float _S1524 = _S1523.z;
            float _S1525 = g_1.z;
            (&k_17)->c_3 = make_float3 (g_1.x * _S1524 - _S1525 * _S1523.x, g_1.y * _S1524 - _S1525 * _S1523.y, 0.0f);
            (&k_17)->w_0 = make_float3 (_S1524, 0.0f, 0.0f);
            (&k_17)->f_0 = - _S1525 * _S1524;
        }
        else
        {
            (&k_17)->c_3 = cross_0(g_1, _S1523);
            (&k_17)->w_0 = _S1523;
            (&k_17)->f_0 = - dot_1(g_1, _S1523);
        }
        FootprintRay_0 _S1526 = k_17;
        float3  _S1527 = e3_0 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e3_0, e3_0)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_18;
        if(surfel_1)
        {
            float _S1528 = _S1527.z;
            float _S1529 = g_1.z;
            (&k_18)->c_3 = make_float3 (g_1.x * _S1528 - _S1529 * _S1527.x, g_1.y * _S1528 - _S1529 * _S1527.y, 0.0f);
            (&k_18)->w_0 = make_float3 (_S1528, 0.0f, 0.0f);
            (&k_18)->f_0 = - _S1529 * _S1528;
        }
        else
        {
            (&k_18)->c_3 = cross_0(g_1, _S1527);
            (&k_18)->w_0 = _S1527;
            (&k_18)->f_0 = - dot_1(g_1, _S1527);
        }
        FootprintRay_0 _S1530 = k_18;
        float3  _S1531 = _S1518.c_3;
        float3  _S1532 = _S1518.w_0;
        float3  _S1533 = _S1522.c_3;
        float3  _S1534 = _S1522.w_0;
        float _S1535 = dot_1(_S1533, _S1533) - r2_5 * dot_1(_S1534, _S1534);
        float3  _S1536 = _S1526.c_3;
        float3  _S1537 = _S1526.w_0;
        float _S1538 = dot_1(_S1536, _S1536) - r2_5 * dot_1(_S1537, _S1537);
        float3  _S1539 = _S1530.c_3;
        float3  _S1540 = _S1530.w_0;
        float _S1541 = dot_1(_S1539, _S1539) - r2_5 * dot_1(_S1540, _S1540);
        if((dot_1(_S1531, _S1531) - r2_5 * dot_1(_S1532, _S1532)) <= 0.0f)
        {
            _S1514 = (_S1518.f_0) > 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        int _S1542 = int(_S1514);
        if(_S1535 <= 0.0f)
        {
            _S1514 = (_S1522.f_0) > 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        int _S1543 = _S1542 + int(_S1514);
        if(_S1538 <= 0.0f)
        {
            _S1514 = (_S1526.f_0) > 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        int _S1544 = _S1543 + int(_S1514);
        if(_S1541 <= 0.0f)
        {
            _S1514 = (_S1530.f_0) > 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        int inside_1 = _S1544 + int(_S1514);
        if(inside_1 != int(0))
        {
            if(inside_1 == int(4))
            {
                _S1513 = int(2);
            }
            else
            {
                _S1513 = int(1);
            }
            break;
        }
        for(;;)
        {
            float3  dc_0 = _S1522.c_3 - _S1518.c_3;
            float3  dw_0 = _S1522.w_0 - _S1518.w_0;
            float lin_0 = dot_1(_S1518.c_3, dc_0) - r2_5 * dot_1(_S1518.w_0, dw_0);
            float quad_0 = dot_1(dc_0, dc_0) - r2_5 * dot_1(dw_0, dw_0);
            if(lin_0 < 0.0f)
            {
                _S1514 = (- lin_0) < quad_0;
            }
            else
            {
                _S1514 = false;
            }
            if(!_S1514)
            {
                _S1514 = false;
                break;
            }
            float s_12 = - lin_0 / quad_0;
            float3  c_4 = _S1518.c_3 + make_float3 (s_12) * dc_0;
            float3  w_1 = _S1518.w_0 + make_float3 (s_12) * dw_0;
            if((dot_1(c_4, c_4) - r2_5 * dot_1(w_1, w_1)) <= 0.0f)
            {
                _S1514 = (_S1518.f_0 + s_12 * (_S1522.f_0 - _S1518.f_0)) > 0.0f;
            }
            else
            {
                _S1514 = false;
            }
            break;
        }
        if(_S1514)
        {
            _S1514 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_1 = _S1526.c_3 - _S1522.c_3;
                float3  dw_1 = _S1526.w_0 - _S1522.w_0;
                float lin_1 = dot_1(_S1522.c_3, dc_1) - r2_5 * dot_1(_S1522.w_0, dw_1);
                float quad_1 = dot_1(dc_1, dc_1) - r2_5 * dot_1(dw_1, dw_1);
                if(lin_1 < 0.0f)
                {
                    _S1514 = (- lin_1) < quad_1;
                }
                else
                {
                    _S1514 = false;
                }
                if(!_S1514)
                {
                    _S1514 = false;
                    break;
                }
                float s_13 = - lin_1 / quad_1;
                float3  c_5 = _S1522.c_3 + make_float3 (s_13) * dc_1;
                float3  w_2 = _S1522.w_0 + make_float3 (s_13) * dw_1;
                if((dot_1(c_5, c_5) - r2_5 * dot_1(w_2, w_2)) <= 0.0f)
                {
                    _S1514 = (_S1522.f_0 + s_13 * (_S1526.f_0 - _S1522.f_0)) > 0.0f;
                }
                else
                {
                    _S1514 = false;
                }
                break;
            }
        }
        if(_S1514)
        {
            _S1514 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_2 = _S1530.c_3 - _S1526.c_3;
                float3  dw_2 = _S1530.w_0 - _S1526.w_0;
                float lin_2 = dot_1(_S1526.c_3, dc_2) - r2_5 * dot_1(_S1526.w_0, dw_2);
                float quad_2 = dot_1(dc_2, dc_2) - r2_5 * dot_1(dw_2, dw_2);
                if(lin_2 < 0.0f)
                {
                    _S1514 = (- lin_2) < quad_2;
                }
                else
                {
                    _S1514 = false;
                }
                if(!_S1514)
                {
                    _S1514 = false;
                    break;
                }
                float s_14 = - lin_2 / quad_2;
                float3  c_6 = _S1526.c_3 + make_float3 (s_14) * dc_2;
                float3  w_3 = _S1526.w_0 + make_float3 (s_14) * dw_2;
                if((dot_1(c_6, c_6) - r2_5 * dot_1(w_3, w_3)) <= 0.0f)
                {
                    _S1514 = (_S1526.f_0 + s_14 * (_S1530.f_0 - _S1526.f_0)) > 0.0f;
                }
                else
                {
                    _S1514 = false;
                }
                break;
            }
        }
        if(_S1514)
        {
            _S1514 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_3 = _S1518.c_3 - _S1530.c_3;
                float3  dw_3 = _S1518.w_0 - _S1530.w_0;
                float lin_3 = dot_1(_S1530.c_3, dc_3) - r2_5 * dot_1(_S1530.w_0, dw_3);
                float quad_3 = dot_1(dc_3, dc_3) - r2_5 * dot_1(dw_3, dw_3);
                if(lin_3 < 0.0f)
                {
                    _S1514 = (- lin_3) < quad_3;
                }
                else
                {
                    _S1514 = false;
                }
                if(!_S1514)
                {
                    _S1514 = false;
                    break;
                }
                float s_15 = - lin_3 / quad_3;
                float3  c_7 = _S1530.c_3 + make_float3 (s_15) * dc_3;
                float3  w_4 = _S1530.w_0 + make_float3 (s_15) * dw_3;
                if((dot_1(c_7, c_7) - r2_5 * dot_1(w_4, w_4)) <= 0.0f)
                {
                    _S1514 = (_S1530.f_0 + s_15 * (_S1518.f_0 - _S1530.f_0)) > 0.0f;
                }
                else
                {
                    _S1514 = false;
                }
                break;
            }
        }
        if(_S1514)
        {
            _S1513 = int(1);
            break;
        }
        if((dot_1(cross_0(e0_0, e1_0), g_1)) <= 0.0f)
        {
            _S1514 = (dot_1(cross_0(e1_0, e2_0), g_1)) <= 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        if(_S1514)
        {
            _S1514 = (dot_1(cross_0(e2_0, e3_0), g_1)) <= 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        if(_S1514)
        {
            _S1514 = (dot_1(cross_0(e3_0, e0_0), g_1)) <= 0.0f;
        }
        else
        {
            _S1514 = false;
        }
        _S1513 = int(_S1514);
        break;
    }
    return _S1513;
}

inline __device__ int footprint_panorama_rays_coverage(float3  mean_12, Matrix<float, 3, 3>  M_5, float opacity_12, bool surfel_2, float3  o_2, float3  d0_1, float3  d1_1, float3  d2_1, float3  d3_1)
{
    int _S1545;
    float _S1546;
    bool _S1547;
    for(;;)
    {
        float _S1548 = dot_1(d0_1, d0_1);
        bool _S1549;
        if(_S1548 == 0.0f)
        {
            _S1549 = true;
        }
        else
        {
            _S1549 = (dot_1(d1_1, d1_1)) == 0.0f;
        }
        if(_S1549)
        {
            _S1549 = true;
        }
        else
        {
            _S1549 = (dot_1(d2_1, d2_1)) == 0.0f;
        }
        if(_S1549)
        {
            _S1549 = true;
        }
        else
        {
            _S1549 = (dot_1(d3_1, d3_1)) == 0.0f;
        }
        if(_S1549)
        {
            _S1545 = int(1);
            break;
        }
        float3  c_8 = o_2 - mean_12;
        float3  g_2 = mul_2(M_5, c_8);
        float3  e0_1 = mul_2(M_5, d0_1);
        float3  e1_1 = mul_2(M_5, d1_1);
        float3  e2_1 = mul_2(M_5, d2_1);
        float3  e3_1 = mul_2(M_5, d3_1);
        float r2_6 = 2.0f * (F32_log((opacity_12 / 0.00392156885936856f)));
        float3  _S1550 = e0_1 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e0_1, e0_1)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_19;
        if(surfel_2)
        {
            float _S1551 = _S1550.z;
            float _S1552 = g_2.z;
            (&k_19)->c_3 = make_float3 (g_2.x * _S1551 - _S1552 * _S1550.x, g_2.y * _S1551 - _S1552 * _S1550.y, 0.0f);
            (&k_19)->w_0 = make_float3 (_S1551, 0.0f, 0.0f);
            (&k_19)->f_0 = - _S1552 * _S1551;
        }
        else
        {
            (&k_19)->c_3 = cross_0(g_2, _S1550);
            (&k_19)->w_0 = _S1550;
            (&k_19)->f_0 = - dot_1(g_2, _S1550);
        }
        FootprintRay_0 _S1553 = k_19;
        float3  _S1554 = e1_1 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e1_1, e1_1)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_20;
        if(surfel_2)
        {
            float _S1555 = _S1554.z;
            float _S1556 = g_2.z;
            (&k_20)->c_3 = make_float3 (g_2.x * _S1555 - _S1556 * _S1554.x, g_2.y * _S1555 - _S1556 * _S1554.y, 0.0f);
            (&k_20)->w_0 = make_float3 (_S1555, 0.0f, 0.0f);
            (&k_20)->f_0 = - _S1556 * _S1555;
        }
        else
        {
            (&k_20)->c_3 = cross_0(g_2, _S1554);
            (&k_20)->w_0 = _S1554;
            (&k_20)->f_0 = - dot_1(g_2, _S1554);
        }
        FootprintRay_0 _S1557 = k_20;
        float3  _S1558 = e2_1 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e2_1, e2_1)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_21;
        if(surfel_2)
        {
            float _S1559 = _S1558.z;
            float _S1560 = g_2.z;
            (&k_21)->c_3 = make_float3 (g_2.x * _S1559 - _S1560 * _S1558.x, g_2.y * _S1559 - _S1560 * _S1558.y, 0.0f);
            (&k_21)->w_0 = make_float3 (_S1559, 0.0f, 0.0f);
            (&k_21)->f_0 = - _S1560 * _S1559;
        }
        else
        {
            (&k_21)->c_3 = cross_0(g_2, _S1558);
            (&k_21)->w_0 = _S1558;
            (&k_21)->f_0 = - dot_1(g_2, _S1558);
        }
        FootprintRay_0 _S1561 = k_21;
        float3  _S1562 = e3_1 * make_float3 ((F32_rsqrt(((F32_max((dot_1(e3_1, e3_1)), (9.99999991097578965e-38f)))))));
        FootprintRay_0 k_22;
        if(surfel_2)
        {
            float _S1563 = _S1562.z;
            float _S1564 = g_2.z;
            (&k_22)->c_3 = make_float3 (g_2.x * _S1563 - _S1564 * _S1562.x, g_2.y * _S1563 - _S1564 * _S1562.y, 0.0f);
            (&k_22)->w_0 = make_float3 (_S1563, 0.0f, 0.0f);
            (&k_22)->f_0 = - _S1564 * _S1563;
        }
        else
        {
            (&k_22)->c_3 = cross_0(g_2, _S1562);
            (&k_22)->w_0 = _S1562;
            (&k_22)->f_0 = - dot_1(g_2, _S1562);
        }
        FootprintRay_0 _S1565 = k_22;
        float3  _S1566 = _S1553.c_3;
        float3  _S1567 = _S1553.w_0;
        float3  _S1568 = _S1557.c_3;
        float3  _S1569 = _S1557.w_0;
        float _S1570 = dot_1(_S1568, _S1568) - r2_6 * dot_1(_S1569, _S1569);
        float3  _S1571 = _S1561.c_3;
        float3  _S1572 = _S1561.w_0;
        float _S1573 = dot_1(_S1571, _S1571) - r2_6 * dot_1(_S1572, _S1572);
        float3  _S1574 = _S1565.c_3;
        float3  _S1575 = _S1565.w_0;
        float _S1576 = dot_1(_S1574, _S1574) - r2_6 * dot_1(_S1575, _S1575);
        if((dot_1(_S1566, _S1566) - r2_6 * dot_1(_S1567, _S1567)) <= 0.0f)
        {
            _S1549 = (_S1553.f_0) > 0.0f;
        }
        else
        {
            _S1549 = false;
        }
        int _S1577 = int(_S1549);
        if(_S1570 <= 0.0f)
        {
            _S1549 = (_S1557.f_0) > 0.0f;
        }
        else
        {
            _S1549 = false;
        }
        int _S1578 = _S1577 + int(_S1549);
        if(_S1573 <= 0.0f)
        {
            _S1549 = (_S1561.f_0) > 0.0f;
        }
        else
        {
            _S1549 = false;
        }
        int _S1579 = _S1578 + int(_S1549);
        if(_S1576 <= 0.0f)
        {
            _S1549 = (_S1565.f_0) > 0.0f;
        }
        else
        {
            _S1549 = false;
        }
        int inside_2 = _S1579 + int(_S1549);
        if(inside_2 != int(0))
        {
            if(inside_2 == int(4))
            {
                _S1545 = int(2);
            }
            else
            {
                _S1545 = int(1);
            }
            break;
        }
        for(;;)
        {
            float3  dc_4 = _S1557.c_3 - _S1553.c_3;
            float3  dw_4 = _S1557.w_0 - _S1553.w_0;
            float lin_4 = dot_1(_S1553.c_3, dc_4) - r2_6 * dot_1(_S1553.w_0, dw_4);
            float quad_4 = dot_1(dc_4, dc_4) - r2_6 * dot_1(dw_4, dw_4);
            if(lin_4 < 0.0f)
            {
                _S1549 = (- lin_4) < quad_4;
            }
            else
            {
                _S1549 = false;
            }
            if(!_S1549)
            {
                _S1549 = false;
                break;
            }
            float s_16 = - lin_4 / quad_4;
            float3  c_9 = _S1553.c_3 + make_float3 (s_16) * dc_4;
            float3  w_5 = _S1553.w_0 + make_float3 (s_16) * dw_4;
            if((dot_1(c_9, c_9) - r2_6 * dot_1(w_5, w_5)) <= 0.0f)
            {
                _S1549 = (_S1553.f_0 + s_16 * (_S1557.f_0 - _S1553.f_0)) > 0.0f;
            }
            else
            {
                _S1549 = false;
            }
            break;
        }
        if(_S1549)
        {
            _S1549 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_5 = _S1561.c_3 - _S1557.c_3;
                float3  dw_5 = _S1561.w_0 - _S1557.w_0;
                float lin_5 = dot_1(_S1557.c_3, dc_5) - r2_6 * dot_1(_S1557.w_0, dw_5);
                float quad_5 = dot_1(dc_5, dc_5) - r2_6 * dot_1(dw_5, dw_5);
                if(lin_5 < 0.0f)
                {
                    _S1549 = (- lin_5) < quad_5;
                }
                else
                {
                    _S1549 = false;
                }
                if(!_S1549)
                {
                    _S1549 = false;
                    break;
                }
                float s_17 = - lin_5 / quad_5;
                float3  c_10 = _S1557.c_3 + make_float3 (s_17) * dc_5;
                float3  w_6 = _S1557.w_0 + make_float3 (s_17) * dw_5;
                if((dot_1(c_10, c_10) - r2_6 * dot_1(w_6, w_6)) <= 0.0f)
                {
                    _S1549 = (_S1557.f_0 + s_17 * (_S1561.f_0 - _S1557.f_0)) > 0.0f;
                }
                else
                {
                    _S1549 = false;
                }
                break;
            }
        }
        if(_S1549)
        {
            _S1549 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_6 = _S1565.c_3 - _S1561.c_3;
                float3  dw_6 = _S1565.w_0 - _S1561.w_0;
                float lin_6 = dot_1(_S1561.c_3, dc_6) - r2_6 * dot_1(_S1561.w_0, dw_6);
                float quad_6 = dot_1(dc_6, dc_6) - r2_6 * dot_1(dw_6, dw_6);
                if(lin_6 < 0.0f)
                {
                    _S1549 = (- lin_6) < quad_6;
                }
                else
                {
                    _S1549 = false;
                }
                if(!_S1549)
                {
                    _S1549 = false;
                    break;
                }
                float s_18 = - lin_6 / quad_6;
                float3  c_11 = _S1561.c_3 + make_float3 (s_18) * dc_6;
                float3  w_7 = _S1561.w_0 + make_float3 (s_18) * dw_6;
                if((dot_1(c_11, c_11) - r2_6 * dot_1(w_7, w_7)) <= 0.0f)
                {
                    _S1549 = (_S1561.f_0 + s_18 * (_S1565.f_0 - _S1561.f_0)) > 0.0f;
                }
                else
                {
                    _S1549 = false;
                }
                break;
            }
        }
        if(_S1549)
        {
            _S1549 = true;
        }
        else
        {
            for(;;)
            {
                float3  dc_7 = _S1553.c_3 - _S1565.c_3;
                float3  dw_7 = _S1553.w_0 - _S1565.w_0;
                float lin_7 = dot_1(_S1565.c_3, dc_7) - r2_6 * dot_1(_S1565.w_0, dw_7);
                float quad_7 = dot_1(dc_7, dc_7) - r2_6 * dot_1(dw_7, dw_7);
                if(lin_7 < 0.0f)
                {
                    _S1549 = (- lin_7) < quad_7;
                }
                else
                {
                    _S1549 = false;
                }
                if(!_S1549)
                {
                    _S1549 = false;
                    break;
                }
                float s_19 = - lin_7 / quad_7;
                float3  c_12 = _S1565.c_3 + make_float3 (s_19) * dc_7;
                float3  w_8 = _S1565.w_0 + make_float3 (s_19) * dw_7;
                if((dot_1(c_12, c_12) - r2_6 * dot_1(w_8, w_8)) <= 0.0f)
                {
                    _S1549 = (_S1565.f_0 + s_19 * (_S1553.f_0 - _S1565.f_0)) > 0.0f;
                }
                else
                {
                    _S1549 = false;
                }
                break;
            }
        }
        if(_S1549)
        {
            _S1545 = int(1);
            break;
        }
        for(;;)
        {
            for(;;)
            {
                float3  n_6 = cross_0(d0_1, d1_1);
                float _S1580 = dot_1(d1_1, d1_1);
                if((dot_1(n_6, n_6)) > (9.999999960041972e-13f * _S1548 * _S1580))
                {
                    _S1549 = (dot_1(n_6, c_8)) > 0.0f;
                }
                else
                {
                    _S1549 = false;
                }
                if(_S1549)
                {
                    _S1545 = int(1);
                    break;
                }
                for(;;)
                {
                    float3  n_7 = cross_0(d1_1, d2_1);
                    float _S1581 = dot_1(n_7, n_7);
                    float _S1582 = 9.999999960041972e-13f * _S1580;
                    float _S1583 = dot_1(d2_1, d2_1);
                    _S1546 = _S1583;
                    if(_S1581 > (_S1582 * _S1583))
                    {
                        _S1549 = (dot_1(n_7, c_8)) > 0.0f;
                    }
                    else
                    {
                        _S1549 = false;
                    }
                    if(_S1549)
                    {
                        _S1545 = int(1);
                        break;
                    }
                    _S1545 = int(3);
                    break;
                }
                if(_S1545 != int(3))
                {
                    break;
                }
                float3  n_8 = cross_0(d2_1, d3_1);
                float _S1584 = dot_1(d3_1, d3_1);
                if((dot_1(n_8, n_8)) > (9.999999960041972e-13f * _S1546 * _S1584))
                {
                    _S1549 = (dot_1(n_8, c_8)) > 0.0f;
                }
                else
                {
                    _S1549 = false;
                }
                if(_S1549)
                {
                    _S1545 = int(1);
                    break;
                }
                for(;;)
                {
                    float3  n_9 = cross_0(d3_1, d0_1);
                    if((dot_1(n_9, n_9)) > (9.999999960041972e-13f * _S1584 * _S1548))
                    {
                        _S1549 = (dot_1(n_9, c_8)) > 0.0f;
                    }
                    else
                    {
                        _S1549 = false;
                    }
                    if(_S1549)
                    {
                        _S1545 = int(1);
                        break;
                    }
                    _S1545 = int(3);
                    break;
                }
                if(_S1545 != int(3))
                {
                    break;
                }
                _S1545 = int(2);
                break;
            }
            bool _S1585 = _S1545 != int(2);
            _S1547 = _S1585;
            if(_S1585)
            {
                break;
            }
            break;
        }
        _S1545 = int(!_S1547);
        break;
    }
    return _S1545;
}

inline __device__ bool aabb_reaches_micro_tile(float4  aabb_0, float bx0_0, float by0_0, float size_0)
{
    bool _S1586;
    if((aabb_0.x) <= (bx0_0 + size_0 - 0.5f))
    {
        _S1586 = (aabb_0.z) >= (bx0_0 + 0.5f);
    }
    else
    {
        _S1586 = false;
    }
    if(_S1586)
    {
        _S1586 = (aabb_0.y) <= (by0_0 + size_0 - 0.5f);
    }
    else
    {
        _S1586 = false;
    }
    if(_S1586)
    {
        _S1586 = (aabb_0.w) >= (by0_0 + 0.5f);
    }
    else
    {
        _S1586 = false;
    }
    return _S1586;
}

inline __device__ float2  abs_0(float2  x_33)
{
    float2  result_15;
    int i_10 = int(0);
    for(;;)
    {
        if(i_10 < int(2))
        {
        }
        else
        {
            break;
        }
        *_slang_vector_get_element_ptr(&result_15, i_10) = (F32_abs((_slang_vector_get_element(x_33, i_10))));
        i_10 = i_10 + int(1);
    }
    return result_15;
}

inline __device__ bool slab_misses_box(float3  slab_0, float2  centre_1, float2  half_extent_0)
{
    float2  _S1587 = float2 {slab_0.x, slab_0.y};
    return (F32_abs((dot_0(_S1587, centre_1) - slab_0.z))) > (1.0f + dot_0(abs_0(_S1587), half_extent_0));
}

inline __device__ float view_radius_3dgs(float3  mean_13, float3  log_scale_1, float logit_opacity_0, float3  campos_0)
{
    float radius_0 = (F32_exp(((F32_max((log_scale_1.x), ((F32_max((log_scale_1.y), (log_scale_1.z))))))))) * (F32_sqrt((2.0f * (F32_log(((F32_max((255.0f / (1.0f + (F32_exp((- logit_opacity_0))))), (1.0f)))))))));
    float dist_0 = length_1(mean_13 - campos_0);
    return radius_0 / ((F32_max((dist_0), (radius_0))) + (F32_sqrt(((F32_max((dist_0 * dist_0 - radius_0 * radius_0), (0.0f)))))));
}

inline __device__ void map_opaque_triangle(float3  mean_14, float4  quat_10, float3  scale_9, float3  * vert0_0, float3  * vert1_0, float3  * vert2_0)
{
    float _S1588 = scale_9.x;
    float sx_0 = (F32_exp((_S1588)));
    float _S1589 = scale_9.y;
    float sy_0 = (F32_exp((_S1589)));
    float sz_0 = scale_9.z - 0.5f * (_S1588 + _S1589);
    float4  _S1590 = normalize_1(quat_10);
    float x_34 = _S1590.y;
    float x2_11 = x_34 * x_34;
    float y2_11 = _S1590.z * _S1590.z;
    float z2_11 = _S1590.w * _S1590.w;
    float xy_11 = _S1590.y * _S1590.z;
    float xz_11 = _S1590.y * _S1590.w;
    float yz_11 = _S1590.z * _S1590.w;
    float wx_11 = _S1590.x * _S1590.y;
    float wy_11 = _S1590.x * _S1590.z;
    float wz_11 = _S1590.x * _S1590.w;
    Matrix<float, 3, 3>  _S1591 = transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_11 + z2_11), 2.0f * (xy_11 + wz_11), 2.0f * (xz_11 - wy_11), 2.0f * (xy_11 - wz_11), 1.0f - 2.0f * (x2_11 + z2_11), 2.0f * (yz_11 + wx_11), 2.0f * (xz_11 + wy_11), 2.0f * (yz_11 - wx_11), 1.0f - 2.0f * (x2_11 + y2_11)));
    *vert0_0 = mul_2(_S1591, make_float3 (sx_0, 0.0f, 0.0f)) + mean_14;
    *vert1_0 = mul_2(_S1591, make_float3 (sx_0 * (-0.5f + sz_0), sy_0, 0.0f)) + mean_14;
    *vert2_0 = mul_2(_S1591, make_float3 (sx_0 * (-0.5f - sz_0), - sy_0, 0.0f)) + mean_14;
    return;
}

inline __device__ bool ray_triangle_intersection_uvt(float3  ray_o_10, float3  ray_d_10, FixedArray<float3 , 3>  verts_0, float * u_4, float * v_4, float * t_3)
{
    float3  v1v0_0 = verts_0[int(1)] - verts_0[int(0)];
    float3  v2v0_0 = verts_0[int(2)] - verts_0[int(0)];
    float3  rov0_0 = ray_o_10 - verts_0[int(0)];
    float3  n_10 = cross_0(v1v0_0, v2v0_0);
    float3  q_7 = cross_0(rov0_0, ray_d_10);
    float d_1 = 1.0f / dot_1(ray_d_10, n_10);
    *u_4 = d_1 * dot_1(- q_7, v2v0_0);
    *v_4 = d_1 * dot_1(q_7, v1v0_0);
    *t_3 = d_1 * dot_1(- n_10, rov0_0);
    bool _S1592;
    if((*u_4) >= 0.0f)
    {
        _S1592 = (*v_4) >= 0.0f;
    }
    else
    {
        _S1592 = false;
    }
    if(_S1592)
    {
        _S1592 = (*u_4 + *v_4) <= 1.0f;
    }
    else
    {
        _S1592 = false;
    }
    if(_S1592)
    {
        _S1592 = (*t_3) >= 0.0f;
    }
    else
    {
        _S1592 = false;
    }
    return _S1592;
}

inline __device__ void _d_clamp_0(DiffPair_float_0 * dpx_13, DiffPair_float_0 * dpMin_0, DiffPair_float_0 * dpMax_0, float dOut_13)
{
    DiffPair_float_0 _S1593 = *dpx_13;
    bool _S1594;
    if(((*dpx_13).primal_0) >= ((*dpMin_0).primal_0))
    {
        _S1594 = ((*dpx_13).primal_0) <= ((*dpMax_0).primal_0);
    }
    else
    {
        _S1594 = false;
    }
    float _S1595;
    if(_S1594)
    {
        _S1595 = dOut_13;
    }
    else
    {
        _S1595 = 0.0f;
    }
    dpx_13->primal_0 = _S1593.primal_0;
    dpx_13->differential_0 = _S1595;
    DiffPair_float_0 _S1596 = *dpMin_0;
    if((_S1593.primal_0) < ((*dpMin_0).primal_0))
    {
        _S1595 = dOut_13;
    }
    else
    {
        _S1595 = 0.0f;
    }
    dpMin_0->primal_0 = _S1596.primal_0;
    dpMin_0->differential_0 = _S1595;
    DiffPair_float_0 _S1597 = *dpMax_0;
    if(((*dpx_13).primal_0) > ((*dpMax_0).primal_0))
    {
        _S1595 = dOut_13;
    }
    else
    {
        _S1595 = 0.0f;
    }
    dpMax_0->primal_0 = _S1597.primal_0;
    dpMax_0->differential_0 = _S1595;
    return;
}

inline __device__ float clamp_0(float x_35, float minBound_0, float maxBound_0)
{
    return (F32_min(((F32_max((x_35), (minBound_0)))), (maxBound_0)));
}

inline __device__ void _d_pow_0(DiffPair_float_0 * dpx_14, DiffPair_float_0 * dpy_6, float dOut_14)
{
    if(((*dpx_14).primal_0) < 9.99999997475242708e-07f)
    {
        dpx_14->primal_0 = (*dpx_14).primal_0;
        dpx_14->differential_0 = 0.0f;
        dpy_6->primal_0 = (*dpy_6).primal_0;
        dpy_6->differential_0 = 0.0f;
    }
    else
    {
        float val_0 = (F32_pow(((*dpx_14).primal_0), ((*dpy_6).primal_0)));
        DiffPair_float_0 _S1598 = *dpx_14;
        float _S1599 = val_0 * (*dpy_6).primal_0 / (*dpx_14).primal_0 * dOut_14;
        dpx_14->primal_0 = (*dpx_14).primal_0;
        dpx_14->differential_0 = _S1599;
        float _S1600 = val_0 * (F32_log((_S1598.primal_0))) * dOut_14;
        dpy_6->primal_0 = (*dpy_6).primal_0;
        dpy_6->differential_0 = _S1600;
    }
    return;
}

inline __device__ float evaluate_alpha_opaque_triangle(FixedArray<float3 , 3>  verts_1, float2  hardness_0, float3  ray_o_11, float3  ray_d_11)
{
    float3  v1v0_1 = verts_1[int(1)] - verts_1[int(0)];
    float3  v2v0_1 = verts_1[int(2)] - verts_1[int(0)];
    float3  rov0_1 = ray_o_11 - verts_1[int(0)];
    float3  n_11 = cross_0(v1v0_1, v2v0_1);
    float3  q_8 = cross_0(rov0_1, ray_d_11);
    float d_2 = 1.0f / dot_1(ray_d_11, n_11);
    float u_5 = d_2 * dot_1(- q_8, v2v0_1);
    float v_5 = d_2 * dot_1(q_8, v1v0_1);
    float t_4 = d_2 * dot_1(- n_11, rov0_1);
    bool _S1601;
    if(u_5 >= 0.0f)
    {
        _S1601 = v_5 >= 0.0f;
    }
    else
    {
        _S1601 = false;
    }
    if(_S1601)
    {
        _S1601 = (u_5 + v_5) <= 1.0f;
    }
    else
    {
        _S1601 = false;
    }
    if(_S1601)
    {
        _S1601 = t_4 >= 0.0f;
    }
    else
    {
        _S1601 = false;
    }
    if(!_S1601)
    {
        return 0.0f;
    }
    float opac_0 = (F32_min(((F32_min((u_5), (v_5)))), ((F32_sqrt((0.5f))) * (1.0f - u_5 - v_5)))) * (2.0f + (F32_sqrt((2.0f))));
    float w_9 = 1.0f - (F32_pow((1.0f - opac_0), (1.0f / (1.0f - clamp_0(hardness_0.y, 0.0f, 0.99989998340606689f)))));
    float o_3 = hardness_0.x;
    float _S1602;
    if(opac_0 < 0.0f)
    {
        _S1602 = 0.0f;
    }
    else
    {
        _S1602 = (F32_min((o_3 * w_9), (0.99500000476837158f)));
    }
    return _S1602;
}

inline __device__ void evaluate_color_opaque_triangle(FixedArray<float3 , 3>  verts_2, FixedArray<float3 , 3>  rgbs_0, float3  ray_o_12, float3  ray_d_12, float3  * color_0, float * depth_4)
{
    float3  v1v0_2 = verts_2[int(1)] - verts_2[int(0)];
    float3  v2v0_2 = verts_2[int(2)] - verts_2[int(0)];
    float3  rov0_2 = ray_o_12 - verts_2[int(0)];
    float3  n_12 = cross_0(v1v0_2, v2v0_2);
    float3  q_9 = cross_0(rov0_2, ray_d_12);
    float d_3 = 1.0f / dot_1(ray_d_12, n_12);
    float u_6 = d_3 * dot_1(- q_9, v2v0_2);
    float v_6 = d_3 * dot_1(q_9, v1v0_2);
    *depth_4 = d_3 * dot_1(- n_12, rov0_2);
    *color_0 = rgbs_0[int(0)] * make_float3 (1.0f - u_6 - v_6) + rgbs_0[int(1)] * make_float3 (u_6) + rgbs_0[int(2)] * make_float3 (v_6);
    return;
}

inline __device__ void s_bwd_prop_sqrt_0(DiffPair_float_0 * _S1603, float _S1604)
{
    _d_sqrt_0(_S1603, _S1604);
    return;
}

inline __device__ void s_bwd_prop_length_impl_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * dpx_15, float _s_dOut_6)
{
    float _S1605 = (*dpx_15).primal_0.x;
    float _S1606 = (*dpx_15).primal_0.y;
    float _S1607 = (*dpx_15).primal_0.z;
    float _S1608 = (*dpx_15).primal_0.w;
    DiffPair_float_0 _S1609;
    (&_S1609)->primal_0 = _S1605 * _S1605 + _S1606 * _S1606 + _S1607 * _S1607 + _S1608 * _S1608;
    (&_S1609)->differential_0 = 0.0f;
    s_bwd_prop_sqrt_0(&_S1609, _s_dOut_6);
    float _S1610 = (*dpx_15).primal_0.w * _S1609.differential_0;
    float _S1611 = _S1610 + _S1610;
    float _S1612 = (*dpx_15).primal_0.z * _S1609.differential_0;
    float _S1613 = _S1612 + _S1612;
    float _S1614 = (*dpx_15).primal_0.y * _S1609.differential_0;
    float _S1615 = _S1614 + _S1614;
    float _S1616 = (*dpx_15).primal_0.x * _S1609.differential_0;
    float _S1617 = _S1616 + _S1616;
    float4  _S1618 = make_float4 (0.0f);
    *&((&_S1618)->w) = _S1611;
    *&((&_S1618)->z) = _S1613;
    *&((&_S1618)->y) = _S1615;
    *&((&_S1618)->x) = _S1617;
    dpx_15->primal_0 = (*dpx_15).primal_0;
    dpx_15->differential_0 = _S1618;
    return;
}

inline __device__ void s_bwd_length_impl_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * _S1619, float _S1620)
{
    s_bwd_prop_length_impl_0(_S1619, _S1620);
    return;
}

inline __device__ void s_bwd_prop_normalize_impl_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * dpx_16, float4  _s_dOut_7)
{
    float _S1621 = length_2((*dpx_16).primal_0);
    float4  _S1622 = (*dpx_16).primal_0 * _s_dOut_7;
    float4  _S1623 = make_float4 (1.0f / _S1621) * _s_dOut_7;
    float _S1624 = - ((_S1622.x + _S1622.y + _S1622.z + _S1622.w) / (_S1621 * _S1621));
    float4  _S1625 = make_float4 (0.0f);
    DiffPair_vectorx3Cfloatx2C4x3E_0 _S1626;
    (&_S1626)->primal_0 = (*dpx_16).primal_0;
    (&_S1626)->differential_0 = _S1625;
    s_bwd_length_impl_0(&_S1626, _S1624);
    float4  _S1627 = _S1623 + _S1626.differential_0;
    dpx_16->primal_0 = (*dpx_16).primal_0;
    dpx_16->differential_0 = _S1627;
    return;
}

inline __device__ void s_bwd_normalize_impl_0(DiffPair_vectorx3Cfloatx2C4x3E_0 * _S1628, float4  _S1629)
{
    s_bwd_prop_normalize_impl_0(_S1628, _S1629);
    return;
}

inline __device__ void map_opaque_triangle_vjp(float3  mean_15, float4  quat_11, float3  scale_10, float3  v_vert0_0, float3  v_vert1_0, float3  v_vert2_0, float3  * v_mean_4, float4  * v_quat_2, float3  * v_scale_2)
{
    float _S1630 = scale_10.x;
    float _S1631 = s_primal_ctx_exp_1(_S1630);
    float _S1632 = scale_10.y;
    float _S1633 = s_primal_ctx_exp_1(_S1632);
    float sz_1 = scale_10.z - 0.5f * (_S1630 + _S1632);
    float4  _S1634 = normalize_1(quat_11);
    float _S1635 = _S1634.y;
    float x2_12 = _S1635 * _S1635;
    float y2_12 = _S1634.z * _S1634.z;
    float z2_12 = _S1634.w * _S1634.w;
    float xy_12 = _S1634.y * _S1634.z;
    float xz_12 = _S1634.y * _S1634.w;
    float yz_12 = _S1634.z * _S1634.w;
    float wx_12 = _S1634.x * _S1634.y;
    float wy_12 = _S1634.x * _S1634.z;
    float wz_12 = _S1634.x * _S1634.w;
    Matrix<float, 3, 3>  _S1636 = transpose_0(makeMatrix<float, 3, 3> (1.0f - 2.0f * (y2_12 + z2_12), 2.0f * (xy_12 + wz_12), 2.0f * (xz_12 - wy_12), 2.0f * (xy_12 - wz_12), 1.0f - 2.0f * (x2_12 + z2_12), 2.0f * (yz_12 + wx_12), 2.0f * (xz_12 + wy_12), 2.0f * (yz_12 - wx_12), 1.0f - 2.0f * (x2_12 + y2_12)));
    float3  _S1637 = make_float3 (_S1631, 0.0f, 0.0f);
    float _S1638 = -0.5f + sz_1;
    float3  _S1639 = make_float3 (_S1631 * _S1638, _S1633, 0.0f);
    float _S1640 = -0.5f - sz_1;
    float3  _S1641 = make_float3 (_S1631 * _S1640, - _S1633, 0.0f);
    Matrix<float, 3, 3>  _S1642 = makeMatrix<float, 3, 3> (0.0f);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1643;
    (&_S1643)->primal_0 = _S1636;
    (&_S1643)->differential_0 = _S1642;
    float3  _S1644 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1645;
    (&_S1645)->primal_0 = _S1641;
    (&_S1645)->differential_0 = _S1644;
    s_bwd_prop_mul_2(&_S1643, &_S1645, v_vert2_0);
    float _S1646 = - _S1645.differential_0.y;
    float _S1647 = _S1640 * _S1645.differential_0.x;
    float _S1648 = - (_S1631 * _S1645.differential_0.x);
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1649;
    (&_S1649)->primal_0 = _S1636;
    (&_S1649)->differential_0 = _S1642;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1650;
    (&_S1650)->primal_0 = _S1639;
    (&_S1650)->differential_0 = _S1644;
    s_bwd_prop_mul_2(&_S1649, &_S1650, v_vert1_0);
    float _S1651 = _S1631 * _S1650.differential_0.x;
    float _S1652 = _S1638 * _S1650.differential_0.x;
    DiffPair_matrixx3Cfloatx2C3x2C3x3E_0 _S1653;
    (&_S1653)->primal_0 = _S1636;
    (&_S1653)->differential_0 = _S1642;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1654;
    (&_S1654)->primal_0 = _S1637;
    (&_S1654)->differential_0 = _S1644;
    s_bwd_prop_mul_2(&_S1653, &_S1654, v_vert0_0);
    Matrix<float, 3, 3>  _S1655 = transpose_0(_S1643.differential_0 + _S1649.differential_0 + _S1653.differential_0);
    float _S1656 = 2.0f * - _S1655.rows[int(2)].z;
    float _S1657 = 2.0f * _S1655.rows[int(2)].y;
    float _S1658 = 2.0f * _S1655.rows[int(2)].x;
    float _S1659 = 2.0f * _S1655.rows[int(1)].z;
    float _S1660 = 2.0f * - _S1655.rows[int(1)].y;
    float _S1661 = 2.0f * _S1655.rows[int(1)].x;
    float _S1662 = 2.0f * _S1655.rows[int(0)].z;
    float _S1663 = 2.0f * _S1655.rows[int(0)].y;
    float _S1664 = 2.0f * - _S1655.rows[int(0)].x;
    float _S1665 = - _S1661 + _S1663;
    float _S1666 = _S1658 + - _S1662;
    float _S1667 = - _S1657 + _S1659;
    float _S1668 = _S1657 + _S1659;
    float _S1669 = _S1658 + _S1662;
    float _S1670 = _S1661 + _S1663;
    float _S1671 = _S1634.w * (_S1660 + _S1664);
    float _S1672 = _S1634.z * (_S1656 + _S1664);
    float _S1673 = _S1634.y * (_S1656 + _S1660);
    float _S1674 = _S1634.x * _S1665 + _S1634.z * _S1668 + _S1634.y * _S1669 + _S1671 + _S1671;
    float _S1675 = _S1634.x * _S1666 + _S1634.w * _S1668 + _S1634.y * _S1670 + _S1672 + _S1672;
    float _S1676 = _S1634.x * _S1667 + _S1634.w * _S1669 + _S1634.z * _S1670 + _S1673 + _S1673;
    float _S1677 = _S1634.w * _S1665 + _S1634.z * _S1666 + _S1634.y * _S1667;
    float4  _S1678 = make_float4 (0.0f);
    float4  _S1679 = _S1678;
    *&((&_S1679)->w) = _S1674;
    *&((&_S1679)->z) = _S1675;
    *&((&_S1679)->y) = _S1676;
    *&((&_S1679)->x) = _S1677;
    DiffPair_vectorx3Cfloatx2C4x3E_0 _S1680;
    (&_S1680)->primal_0 = quat_11;
    (&_S1680)->differential_0 = _S1678;
    s_bwd_normalize_impl_0(&_S1680, _S1679);
    float _S1681 = _S1648 + _S1651;
    float _S1682 = 0.5f * - _S1681;
    float _S1683 = _S1646 + _S1650.differential_0.y;
    DiffPair_float_0 _S1684;
    (&_S1684)->primal_0 = _S1632;
    (&_S1684)->differential_0 = 0.0f;
    s_bwd_prop_exp_1(&_S1684, _S1683);
    float _S1685 = _S1682 + _S1684.differential_0;
    float _S1686 = _S1647 + _S1652 + _S1654.differential_0.x;
    DiffPair_float_0 _S1687;
    (&_S1687)->primal_0 = _S1630;
    (&_S1687)->differential_0 = 0.0f;
    s_bwd_prop_exp_1(&_S1687, _S1686);
    float3  _S1688 = make_float3 (_S1682 + _S1687.differential_0, _S1685, _S1681);
    *v_mean_4 = v_vert2_0 + v_vert1_0 + v_vert0_0;
    *v_quat_2 = _S1680.differential_0;
    *v_scale_2 = _S1688;
    return;
}

inline __device__ void evaluate_opaque_triangle_frag(FixedArray<float3 , 3>  verts_3, float3  base_0, float3  ch0_0, float3  ch1_0, float2  hardness_1, float3  ray_o_13, float3  ray_d_13, float * alpha_0, float3  * color_1, float * depth_5, float3  * normal_3)
{
    float _S1689;
    float3  _S1690;
    float _S1691;
    float _S1692;
    float _S1693;
    float _S1694;
    for(;;)
    {
        float3  v1v0_3 = verts_3[int(1)] - verts_3[int(0)];
        float3  v2v0_3 = verts_3[int(2)] - verts_3[int(0)];
        float3  rov0_3 = ray_o_13 - verts_3[int(0)];
        float3  n_13 = cross_0(v1v0_3, v2v0_3);
        _S1690 = n_13;
        float3  q_10 = cross_0(rov0_3, ray_d_13);
        float _S1695 = dot_1(ray_d_13, n_13);
        _S1691 = _S1695;
        float d_4 = 1.0f / _S1695;
        float _S1696 = dot_1(- q_10, v2v0_3);
        _S1692 = _S1696;
        float u_7 = d_4 * _S1696;
        float _S1697 = dot_1(q_10, v1v0_3);
        _S1693 = _S1697;
        float v_7 = d_4 * _S1697;
        float _S1698 = dot_1(- n_13, rov0_3);
        _S1694 = _S1698;
        float t_5 = d_4 * _S1698;
        bool _S1699;
        if(u_7 >= 0.0f)
        {
            _S1699 = v_7 >= 0.0f;
        }
        else
        {
            _S1699 = false;
        }
        if(_S1699)
        {
            _S1699 = (u_7 + v_7) <= 1.0f;
        }
        else
        {
            _S1699 = false;
        }
        if(_S1699)
        {
            _S1699 = t_5 >= 0.0f;
        }
        else
        {
            _S1699 = false;
        }
        if(!_S1699)
        {
            _S1689 = 0.0f;
            break;
        }
        float opac_1 = (F32_min(((F32_min((u_7), (v_7)))), ((F32_sqrt((0.5f))) * (1.0f - u_7 - v_7)))) * (2.0f + (F32_sqrt((2.0f))));
        float w_10 = 1.0f - (F32_pow((1.0f - opac_1), (1.0f / (1.0f - clamp_0(hardness_1.y, 0.0f, 0.99989998340606689f)))));
        float o_4 = hardness_1.x;
        if(opac_1 < 0.0f)
        {
            _S1689 = 0.0f;
        }
        else
        {
            _S1689 = (F32_min((o_4 * w_10), (0.99500000476837158f)));
        }
        break;
    }
    FixedArray<float3 , 3>  rgbs_1;
    float3  _S1700 = make_float3 (0.0f);
    rgbs_1[int(0)] = max_0(base_0 + ch0_0, _S1700);
    float3  _S1701 = base_0 - ch0_0 * make_float3 (0.5f);
    float3  _S1702 = ch1_0 * make_float3 ((F32_sqrt((0.75f))));
    rgbs_1[int(1)] = max_0(_S1701 + _S1702, _S1700);
    rgbs_1[int(2)] = max_0(_S1701 - _S1702, _S1700);
    FixedArray<float3 , 3>  _S1703 = rgbs_1;
    float d_5 = 1.0f / _S1691;
    float u_8 = d_5 * _S1692;
    float v_8 = d_5 * _S1693;
    float c_depth_0 = d_5 * _S1694;
    float3  c_rgb_0 = _S1703[int(0)] * make_float3 (1.0f - u_8 - v_8) + _S1703[int(1)] * make_float3 (u_8) + _S1703[int(2)] * make_float3 (v_8);
    float3  nrm_0 = normalize_0(_S1690);
    float3  nrm_1;
    if((dot_1(nrm_0, ray_d_13)) > 0.0f)
    {
        nrm_1 = - nrm_0;
    }
    else
    {
        nrm_1 = nrm_0;
    }
    *alpha_0 = _S1689;
    *color_1 = c_rgb_0;
    *depth_5 = c_depth_0;
    *normal_3 = nrm_1;
    return;
}

inline __device__ float s_primal_ctx_sqrt_0(float _S1704)
{
    return (F32_sqrt((_S1704)));
}

inline __device__ float s_primal_ctx_clamp_0(float _S1705, float _S1706, float _S1707)
{
    return clamp_0(_S1705, _S1706, _S1707);
}

inline __device__ float s_primal_ctx_pow_0(float _S1708, float _S1709)
{
    return (F32_pow((_S1708), (_S1709)));
}

inline __device__ float3  s_primal_ctx_max_0(float3  _S1710, float3  _S1711)
{
    return max_0(_S1710, _S1711);
}

inline __device__ void s_bwd_prop_length_impl_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpx_17, float _s_dOut_8)
{
    float _S1712 = (*dpx_17).primal_0.x;
    float _S1713 = (*dpx_17).primal_0.y;
    float _S1714 = (*dpx_17).primal_0.z;
    DiffPair_float_0 _S1715;
    (&_S1715)->primal_0 = _S1712 * _S1712 + _S1713 * _S1713 + _S1714 * _S1714;
    (&_S1715)->differential_0 = 0.0f;
    s_bwd_prop_sqrt_0(&_S1715, _s_dOut_8);
    float _S1716 = (*dpx_17).primal_0.z * _S1715.differential_0;
    float _S1717 = _S1716 + _S1716;
    float _S1718 = (*dpx_17).primal_0.y * _S1715.differential_0;
    float _S1719 = _S1718 + _S1718;
    float _S1720 = (*dpx_17).primal_0.x * _S1715.differential_0;
    float _S1721 = _S1720 + _S1720;
    float3  _S1722 = make_float3 (0.0f);
    *&((&_S1722)->z) = _S1717;
    *&((&_S1722)->y) = _S1719;
    *&((&_S1722)->x) = _S1721;
    dpx_17->primal_0 = (*dpx_17).primal_0;
    dpx_17->differential_0 = _S1722;
    return;
}

inline __device__ void s_bwd_length_impl_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1723, float _S1724)
{
    s_bwd_prop_length_impl_1(_S1723, _S1724);
    return;
}

inline __device__ void s_bwd_prop_normalize_impl_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * dpx_18, float3  _s_dOut_9)
{
    float _S1725 = length_1((*dpx_18).primal_0);
    float3  _S1726 = (*dpx_18).primal_0 * _s_dOut_9;
    float3  _S1727 = make_float3 (1.0f / _S1725) * _s_dOut_9;
    float _S1728 = - ((_S1726.x + _S1726.y + _S1726.z) / (_S1725 * _S1725));
    float3  _S1729 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1730;
    (&_S1730)->primal_0 = (*dpx_18).primal_0;
    (&_S1730)->differential_0 = _S1729;
    s_bwd_length_impl_1(&_S1730, _S1728);
    float3  _S1731 = _S1727 + _S1730.differential_0;
    dpx_18->primal_0 = (*dpx_18).primal_0;
    dpx_18->differential_0 = _S1731;
    return;
}

inline __device__ void s_bwd_normalize_impl_1(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1732, float3  _S1733)
{
    s_bwd_prop_normalize_impl_1(_S1732, _S1733);
    return;
}

inline __device__ void s_bwd_prop_max_0(DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1734, DiffPair_vectorx3Cfloatx2C3x3E_0 * _S1735, float3  _S1736)
{
    _d_max_vector_0(_S1734, _S1735, _S1736);
    return;
}

inline __device__ void s_bwd_prop_pow_0(DiffPair_float_0 * _S1737, DiffPair_float_0 * _S1738, float _S1739)
{
    _d_pow_0(_S1737, _S1738, _S1739);
    return;
}

inline __device__ void s_bwd_prop_clamp_0(DiffPair_float_0 * _S1740, DiffPair_float_0 * _S1741, DiffPair_float_0 * _S1742, float _S1743)
{
    _d_clamp_0(_S1740, _S1741, _S1742, _S1743);
    return;
}

inline __device__ void evaluate_opaque_triangle_frag_vjp(FixedArray<float3 , 3>  verts_4, float3  base_1, float3  ch0_1, float3  ch1_1, float2  hardness_2, float3  ray_o_14, float3  ray_d_14, float v_alpha_2, float3  v_color_0, float v_depth_3, float3  v_normal_2, FixedArray<float3 , 3>  * v_verts_0, float3  * v_base_0, float3  * v_ch0_0, float3  * v_ch1_0, float2  * v_hardness_0, float3  * v_ray_o_5, float3  * v_ray_d_5)
{
    float3  v1v0_4 = verts_4[int(1)] - verts_4[int(0)];
    float3  v2v0_4 = verts_4[int(2)] - verts_4[int(0)];
    float3  rov0_4 = ray_o_14 - verts_4[int(0)];
    float3  _S1744 = s_primal_ctx_cross_0(v1v0_4, v2v0_4);
    float3  _S1745 = s_primal_ctx_cross_0(rov0_4, ray_d_14);
    float _S1746 = s_primal_ctx_dot_0(ray_d_14, _S1744);
    float d_6 = 1.0f / _S1746;
    float _S1747 = _S1746 * _S1746;
    float3  _S1748 = - _S1745;
    float _S1749 = s_primal_ctx_dot_0(_S1748, v2v0_4);
    float u_9 = d_6 * _S1749;
    float _S1750 = s_primal_ctx_dot_0(_S1745, v1v0_4);
    float v_9 = d_6 * _S1750;
    float3  _S1751 = - _S1744;
    float _S1752 = s_primal_ctx_dot_0(_S1751, rov0_4);
    float t_6 = d_6 * _S1752;
    bool _S1753;
    if(u_9 >= 0.0f)
    {
        _S1753 = v_9 >= 0.0f;
    }
    else
    {
        _S1753 = false;
    }
    if(_S1753)
    {
        _S1753 = (u_9 + v_9) <= 1.0f;
    }
    else
    {
        _S1753 = false;
    }
    if(_S1753)
    {
        _S1753 = t_6 >= 0.0f;
    }
    else
    {
        _S1753 = false;
    }
    bool _S1754 = !!_S1753;
    float _S1755;
    float _S1756;
    float _S1757;
    float _S1758;
    float _S1759;
    float _S1760;
    float _S1761;
    float _S1762;
    float _S1763;
    float _S1764;
    float _S1765;
    if(_S1754)
    {
        float _S1766 = (F32_min((u_9), (v_9)));
        float _S1767 = s_primal_ctx_sqrt_0(0.5f);
        float _S1768 = _S1767 * (1.0f - u_9 - v_9);
        float _S1769 = 2.0f + s_primal_ctx_sqrt_0(2.0f);
        float opac_2 = (F32_min((_S1766), (_S1768))) * _S1769;
        float _S1770 = hardness_2.y;
        float _S1771 = 1.0f - opac_2;
        float _S1772 = 1.0f - s_primal_ctx_clamp_0(_S1770, 0.0f, 0.99989998340606689f);
        float _S1773 = 1.0f / _S1772;
        float _S1774 = _S1772 * _S1772;
        float w_11 = 1.0f - s_primal_ctx_pow_0(_S1771, _S1773);
        float o_5 = hardness_2.x;
        bool _S1775 = opac_2 < 0.0f;
        if(_S1775)
        {
            _S1755 = 0.0f;
        }
        else
        {
            _S1755 = o_5 * w_11;
        }
        _S1753 = _S1775;
        _S1756 = o_5;
        _S1757 = w_11;
        _S1758 = _S1771;
        _S1759 = _S1773;
        _S1760 = _S1774;
        _S1761 = _S1770;
        _S1762 = _S1769;
        _S1763 = _S1766;
        _S1764 = _S1768;
        _S1765 = _S1767;
    }
    else
    {
        _S1753 = false;
        _S1755 = 0.0f;
        _S1756 = 0.0f;
        _S1757 = 0.0f;
        _S1758 = 0.0f;
        _S1759 = 0.0f;
        _S1760 = 0.0f;
        _S1761 = 0.0f;
        _S1762 = 0.0f;
        _S1763 = 0.0f;
        _S1764 = 0.0f;
        _S1765 = 0.0f;
    }
    float3  _S1776 = base_1 + ch0_1;
    float3  _S1777 = make_float3 (0.0f);
    float3  _S1778 = s_primal_ctx_max_0(_S1776, _S1777);
    float _S1779 = s_primal_ctx_sqrt_0(0.75f);
    float3  _S1780 = make_float3 (_S1779);
    float3  _S1781 = base_1 - ch0_1 * make_float3 (0.5f);
    float3  _S1782 = ch1_1 * make_float3 (_S1779);
    float3  _S1783 = _S1781 + _S1782;
    float3  _S1784 = s_primal_ctx_max_0(_S1783, _S1777);
    float3  _S1785 = _S1781 - _S1782;
    float3  _S1786 = s_primal_ctx_max_0(_S1785, _S1777);
    float d_7 = 1.0f / _S1746;
    float u_10 = d_7 * _S1749;
    float3  _S1787 = make_float3 (u_10);
    float v_10 = d_7 * _S1750;
    float3  _S1788 = make_float3 (v_10);
    float3  _S1789 = make_float3 (1.0f - u_10 - v_10);
    float3  _S1790 = normalize_0(_S1744);
    float2  _S1791 = make_float2 (0.0f);
    float3  _S1792;
    if((s_primal_ctx_dot_0(_S1790, ray_d_14)) > 0.0f)
    {
        _S1792 = - v_normal_2;
    }
    else
    {
        _S1792 = v_normal_2;
    }
    float3  _S1793 = make_float3 (0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1794;
    (&_S1794)->primal_0 = _S1790;
    (&_S1794)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1795;
    (&_S1795)->primal_0 = ray_d_14;
    (&_S1795)->differential_0 = _S1793;
    s_bwd_prop_dot_0(&_S1794, &_S1795, 0.0f);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1796 = _S1795;
    float3  _S1797 = _S1794.differential_0 + _S1792;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1798;
    (&_S1798)->primal_0 = _S1744;
    (&_S1798)->differential_0 = _S1793;
    s_bwd_normalize_impl_1(&_S1798, _S1797);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1799 = _S1798;
    float3  _S1800 = _S1786 * v_color_0;
    float3  _S1801 = _S1788 * v_color_0;
    float3  _S1802 = _S1784 * v_color_0;
    float3  _S1803 = _S1787 * v_color_0;
    float3  _S1804 = _S1778 * v_color_0;
    float3  _S1805 = _S1789 * v_color_0;
    float _S1806 = - (_S1804.x + _S1804.y + _S1804.z);
    float _S1807 = d_7 * v_depth_3;
    float _S1808 = _S1806 + _S1800.x + _S1800.y + _S1800.z;
    float _S1809 = d_7 * _S1808;
    float _S1810 = _S1806 + _S1802.x + _S1802.y + _S1802.z;
    float _S1811 = d_7 * _S1810;
    float _S1812 = - ((_S1752 * v_depth_3 + _S1750 * _S1808 + _S1749 * _S1810) / _S1747);
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1813;
    (&_S1813)->primal_0 = _S1785;
    (&_S1813)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1814;
    (&_S1814)->primal_0 = _S1777;
    (&_S1814)->differential_0 = _S1793;
    s_bwd_prop_max_0(&_S1813, &_S1814, _S1801);
    float3  _S1815 = - _S1813.differential_0;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1816;
    (&_S1816)->primal_0 = _S1783;
    (&_S1816)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1817;
    (&_S1817)->primal_0 = _S1777;
    (&_S1817)->differential_0 = _S1793;
    s_bwd_prop_max_0(&_S1816, &_S1817, _S1803);
    float3  _S1818 = _S1780 * (_S1815 + _S1816.differential_0);
    float3  _S1819 = _S1813.differential_0 + _S1816.differential_0;
    float3  _S1820 = make_float3 (0.5f) * - _S1819;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1821;
    (&_S1821)->primal_0 = _S1776;
    (&_S1821)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1822;
    (&_S1822)->primal_0 = _S1777;
    (&_S1822)->differential_0 = _S1793;
    s_bwd_prop_max_0(&_S1821, &_S1822, _S1805);
    float3  _S1823 = _S1819 + _S1821.differential_0;
    float3  _S1824 = _S1820 + _S1821.differential_0;
    float2  _S1825;
    if(_S1754)
    {
        if(_S1753)
        {
            _S1755 = 0.0f;
            _S1756 = 0.0f;
        }
        else
        {
            DiffPair_float_0 _S1826;
            (&_S1826)->primal_0 = _S1755;
            (&_S1826)->differential_0 = 0.0f;
            DiffPair_float_0 _S1827;
            (&_S1827)->primal_0 = 0.99500000476837158f;
            (&_S1827)->differential_0 = 0.0f;
            _d_min_0(&_S1826, &_S1827, v_alpha_2);
            float _S1828 = _S1756 * _S1826.differential_0;
            _S1755 = _S1757 * _S1826.differential_0;
            _S1756 = _S1828;
        }
        float _S1829 = - _S1756;
        DiffPair_float_0 _S1830;
        (&_S1830)->primal_0 = _S1758;
        (&_S1830)->differential_0 = 0.0f;
        DiffPair_float_0 _S1831;
        (&_S1831)->primal_0 = _S1759;
        (&_S1831)->differential_0 = 0.0f;
        s_bwd_prop_pow_0(&_S1830, &_S1831, _S1829);
        float _S1832 = - - (_S1831.differential_0 / _S1760);
        float s_diff_opac_T_0 = - _S1830.differential_0;
        DiffPair_float_0 _S1833;
        (&_S1833)->primal_0 = _S1761;
        (&_S1833)->differential_0 = 0.0f;
        DiffPair_float_0 _S1834;
        (&_S1834)->primal_0 = 0.0f;
        (&_S1834)->differential_0 = 0.0f;
        DiffPair_float_0 _S1835;
        (&_S1835)->primal_0 = 0.99989998340606689f;
        (&_S1835)->differential_0 = 0.0f;
        s_bwd_prop_clamp_0(&_S1833, &_S1834, &_S1835, _S1832);
        float _S1836 = _S1762 * s_diff_opac_T_0;
        DiffPair_float_0 _S1837;
        (&_S1837)->primal_0 = _S1763;
        (&_S1837)->differential_0 = 0.0f;
        DiffPair_float_0 _S1838;
        (&_S1838)->primal_0 = _S1764;
        (&_S1838)->differential_0 = 0.0f;
        _d_min_0(&_S1837, &_S1838, _S1836);
        float _S1839 = - (_S1765 * _S1838.differential_0);
        DiffPair_float_0 _S1840;
        (&_S1840)->primal_0 = u_9;
        (&_S1840)->differential_0 = 0.0f;
        DiffPair_float_0 _S1841;
        (&_S1841)->primal_0 = v_9;
        (&_S1841)->differential_0 = 0.0f;
        _d_min_0(&_S1840, &_S1841, _S1837.differential_0);
        float2  _S1842 = make_float2 (_S1755, _S1833.differential_0);
        float _S1843 = _S1839 + _S1841.differential_0;
        _S1755 = _S1839 + _S1840.differential_0;
        _S1756 = _S1843;
        _S1825 = _S1842;
    }
    else
    {
        _S1755 = 0.0f;
        _S1756 = 0.0f;
        _S1825 = _S1791;
    }
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1844;
    (&_S1844)->primal_0 = _S1751;
    (&_S1844)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1845;
    (&_S1845)->primal_0 = rov0_4;
    (&_S1845)->differential_0 = _S1793;
    s_bwd_prop_dot_0(&_S1844, &_S1845, _S1807);
    float3  _S1846 = - _S1844.differential_0;
    float _S1847 = _S1750 * _S1756;
    float _S1848 = d_6 * _S1756 + _S1809;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1849;
    (&_S1849)->primal_0 = _S1745;
    (&_S1849)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1850;
    (&_S1850)->primal_0 = v1v0_4;
    (&_S1850)->differential_0 = _S1793;
    s_bwd_prop_dot_0(&_S1849, &_S1850, _S1848);
    float _S1851 = _S1749 * _S1755;
    float _S1852 = d_6 * _S1755 + _S1811;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1853;
    (&_S1853)->primal_0 = _S1748;
    (&_S1853)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1854;
    (&_S1854)->primal_0 = v2v0_4;
    (&_S1854)->differential_0 = _S1793;
    s_bwd_prop_dot_0(&_S1853, &_S1854, _S1852);
    float3  _S1855 = - _S1853.differential_0;
    float _S1856 = - ((_S1847 + _S1851) / _S1747) + _S1812;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1857;
    (&_S1857)->primal_0 = ray_d_14;
    (&_S1857)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1858;
    (&_S1858)->primal_0 = _S1744;
    (&_S1858)->differential_0 = _S1793;
    s_bwd_prop_dot_0(&_S1857, &_S1858, _S1856);
    float3  _S1859 = _S1849.differential_0 + _S1855;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1860;
    (&_S1860)->primal_0 = rov0_4;
    (&_S1860)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1861;
    (&_S1861)->primal_0 = ray_d_14;
    (&_S1861)->differential_0 = _S1793;
    s_bwd_prop_cross_0(&_S1860, &_S1861, _S1859);
    float3  _S1862 = _S1846 + _S1858.differential_0 + _S1799.differential_0;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1863;
    (&_S1863)->primal_0 = v1v0_4;
    (&_S1863)->differential_0 = _S1793;
    DiffPair_vectorx3Cfloatx2C3x3E_0 _S1864;
    (&_S1864)->primal_0 = v2v0_4;
    (&_S1864)->differential_0 = _S1793;
    s_bwd_prop_cross_0(&_S1863, &_S1864, _S1862);
    float3  _S1865 = _S1845.differential_0 + _S1860.differential_0;
    float3  _S1866 = _S1854.differential_0 + _S1864.differential_0;
    float3  _S1867 = _S1850.differential_0 + _S1863.differential_0;
    float3  _S1868 = - _S1865 + - _S1866 + - _S1867;
    float3  _S1869 = _S1857.differential_0 + _S1861.differential_0 + _S1796.differential_0;
    FixedArray<float3 , 3>  _S1870;
    _S1870[int(0)] = _S1793;
    _S1870[int(1)] = _S1793;
    _S1870[int(2)] = _S1793;
    _S1870[int(2)] = _S1866;
    _S1870[int(0)] = _S1868;
    _S1870[int(1)] = _S1867;
    *v_verts_0 = _S1870;
    *v_base_0 = _S1823;
    *v_ch0_0 = _S1824;
    *v_ch1_0 = _S1818;
    *v_hardness_0 = _S1825;
    *v_ray_o_5 = _S1865;
    *v_ray_d_5 = _S1869;
    return;
}

