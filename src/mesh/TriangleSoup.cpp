// TriangleSoup.cpp -- see TriangleSoup.h. The math mirrors the parity
// reference (backend/tests/triangle_parity.cpp's cpu_ref) and the fragment
// (backend/vulkan/shaders/rasterize_fwd_triangle.slang) so an exported soup
// meshes to what the rasterizer renders.

#include "mesh/TriangleSoup.h"

#include <algorithm>
#include <array>
#include <cmath>

namespace meshing {
namespace {

using V3 = std::array<float, 3>;

// normalized_quat_to_rotmat (projection_utils.slang:76), w-first, normalized.
void quat_to_rotmat(const float* q, float M[3][3]) {
    float w = q[0], x = q[1], y = q[2], z = q[3];
    const float n = std::sqrt(w * w + x * x + y * y + z * z);
    if (n > 0.0f) { w /= n; x /= n; y /= n; z /= n; }
    const float x2 = x * x, y2 = y * y, z2 = z * z;
    const float xy = x * y, xz = x * z, yz = y * z;
    const float wx = w * x, wy = w * y, wz = w * z;
    M[0][0] = 1.f - 2.f * (y2 + z2); M[0][1] = 2.f * (xy - wz); M[0][2] = 2.f * (xz + wy);
    M[1][0] = 2.f * (xy + wz);       M[1][1] = 1.f - 2.f * (x2 + z2); M[1][2] = 2.f * (yz - wx);
    M[2][0] = 2.f * (xz - wy);       M[2][1] = 2.f * (yz + wx);       M[2][2] = 1.f - 2.f * (x2 + y2);
}

bool finite3(const float* v) {
    return std::isfinite(v[0]) && std::isfinite(v[1]) && std::isfinite(v[2]);
}

unsigned char quantize(float v) {
    const float c = std::min(std::max(v, 0.0f), 1.0f) * 255.0f;
    return static_cast<unsigned char>(std::lrint(c));
}

}  // namespace

MeshData triangle_soup_to_mesh(const float* means, const float* quats,
                               const float* scales, const float* dc,
                               const float* ch_coeffs, int64_t num,
                               int64_t* kept) {
    MeshData mesh;
    mesh.V.reserve((size_t)num * 3);
    mesh.F.reserve((size_t)num);
    mesh.N.reserve((size_t)num * 3);
    mesh.C.reserve((size_t)num * 3);
    int64_t wrote = 0;
    for (int64_t i = 0; i < num; i++) {
        const float* mean = means + i * 3;
        const float* quat = quats + i * 4;
        const float* scale = scales + i * 3;
        const float* d = dc + i * 3;
        const float* ch = ch_coeffs + i * 6;
        if (!finite3(mean) || !finite3(scale) || !finite3(d) ||
            !std::isfinite(quat[0]) || !std::isfinite(quat[1]) ||
            !std::isfinite(quat[2]) || !std::isfinite(quat[3]) ||
            !finite3(ch) || !finite3(ch + 3))
            continue;
        // map_opaque_triangle, verbatim: the parked-scale trick keeps the
        // triangle in the x-y plane while scale.z stays trainable.
        float M[3][3];
        quat_to_rotmat(quat, M);
        const float sx = std::exp(scale[0]), sy = std::exp(scale[1]);
        const float sz = scale[2] - 0.5f * (scale[0] + scale[1]);
        const V3 local[3] = {{sx, 0.0f, 0.0f},
                             {sx * (-0.5f + sz), sy, 0.0f},
                             {sx * (-0.5f - sz), -sy, 0.0f}};
        V3 verts[3];
        for (int k = 0; k < 3; k++)
            verts[k] = {{M[0][0] * local[k][0] + M[0][1] * local[k][1] + M[0][2] * local[k][2] + mean[0],
                         M[1][0] * local[k][0] + M[1][1] * local[k][1] + M[1][2] * local[k][2] + mean[1],
                         M[2][0] * local[k][0] + M[2][1] * local[k][1] + M[2][2] * local[k][2] + mean[2]}};
        // The plane normal, unflipped (the rasterizer flips per pixel). Never
        // degenerate: in local space cross.z = 3 sx sy > 0, and a rotation
        // preserves it, so the world cross is never zero either.
        const V3 e0 = {verts[1][0] - verts[0][0], verts[1][1] - verts[0][1], verts[1][2] - verts[0][2]};
        const V3 e1 = {verts[2][0] - verts[0][0], verts[2][1] - verts[0][1], verts[2][2] - verts[0][2]};
        V3 n = {e0[1] * e1[2] - e0[2] * e1[1], e0[2] * e1[0] - e0[0] * e1[2], e0[0] * e1[1] - e0[1] * e1[0]};
        const float ln = std::sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
        if (ln > 0.0f) { n[0] /= ln; n[1] /= ln; n[2] /= ln; }
        // The three vertex colours (QUAL-5 C4): ch rides on braw = raw + 0.5
        // unclamped; the single clamp IS the reference colormap
        // (eval3d.slang:116-119), mirroring rasterize_fwd_triangle.slang.
        const float s75 = std::sqrt(0.75f);
        V3 rgbs[3];
        for (int c = 0; c < 3; c++) {
            const float base = 0.28209479177387814f * d[c] + 0.5f;
            rgbs[0][c] = std::max(base + ch[c], 0.0f);
            rgbs[1][c] = std::max(base - 0.5f * ch[c] + s75 * ch[3 + c], 0.0f);
            rgbs[2][c] = std::max(base - 0.5f * ch[c] - s75 * ch[3 + c], 0.0f);
        }
        const int v0 = (int)mesh.V.size();
        for (int k = 0; k < 3; k++) {
            mesh.V.push_back(verts[k]);
            mesh.N.push_back(n);
            mesh.C.push_back({quantize(rgbs[k][0]), quantize(rgbs[k][1]), quantize(rgbs[k][2])});
        }
        mesh.F.push_back({v0, v0 + 1, v0 + 2});
        wrote++;
    }
    if (kept) *kept = wrote;
    return mesh;
}

}  // namespace meshing