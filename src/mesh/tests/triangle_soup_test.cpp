// triangle_soup_test.cpp -- TriangleSoup.h's soup-to-mesh adapter (TS-6):
// corners, faces, normals and vertex colours against the CPU reference
// formulas (backend/tests/triangle_parity.cpp's cpu_ref), non-finite rows
// dropped, and the written PLY reads back through meshing::read_mesh. Run:
// ./triangle_soup_test.

#include "mesh/MeshExport.h"
#include "mesh/MeshImport.h"
#include "mesh/TriangleSoup.h"

#include <array>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <limits>
#include <random>
#include <string>
#include <vector>

namespace fs = std::filesystem;
using namespace meshing;

static int g_failures = 0;

static void check(bool ok, const std::string& what) {
    std::printf("%s %s\n", ok ? "ok  " : "FAIL", what.c_str());
    if (!ok) g_failures++;
}

// ---------------------------------------------------------------------------
// The reference: triangle_parity's cpu_ref formulas, self-contained.
// ---------------------------------------------------------------------------
namespace ref {

struct V3 { float x, y, z; };

void quat_to_rotmat(const float q[4], float M[3][3]) {
    float w = q[0], x = q[1], y = q[2], z = q[3];
    float n = std::sqrt(w * w + x * x + y * y + z * z);
    if (n > 0.0f) { w /= n; x /= n; y /= n; z /= n; }
    float x2 = x * x, y2 = y * y, z2 = z * z;
    float xy = x * y, xz = x * z, yz = y * z;
    float wx = w * x, wy = w * y, wz = w * z;
    M[0][0] = 1.f - 2.f * (y2 + z2); M[0][1] = 2.f * (xy - wz); M[0][2] = 2.f * (xz + wy);
    M[1][0] = 2.f * (xy + wz);       M[1][1] = 1.f - 2.f * (x2 + z2); M[1][2] = 2.f * (yz - wx);
    M[2][0] = 2.f * (xz - wy);       M[2][1] = 2.f * (yz + wx);       M[2][2] = 1.f - 2.f * (x2 + y2);
}

struct Tri {
    std::array<float, 3> verts[3];
    std::array<float, 3> normal;
    std::array<unsigned char, 3> rgb[3];
};

Tri one(const float* mean, const float* quat, const float* scale,
        const float* dc, const float* ch) {
    Tri t;
    float M[3][3];
    quat_to_rotmat(quat, M);
    float sx = std::exp(scale[0]), sy = std::exp(scale[1]);
    float sz = scale[2] - 0.5f * (scale[0] + scale[1]);
    const V3 local[3] = {{sx, 0.0f, 0.0f},
                         {sx * (-0.5f + sz), sy, 0.0f},
                         {sx * (-0.5f - sz), -sy, 0.0f}};
    for (int k = 0; k < 3; k++) {
        const V3& l = local[k];
        t.verts[k] = {{M[0][0] * l.x + M[0][1] * l.y + M[0][2] * l.z + mean[0],
                       M[1][0] * l.x + M[1][1] * l.y + M[1][2] * l.z + mean[1],
                       M[2][0] * l.x + M[2][1] * l.y + M[2][2] * l.z + mean[2]}};
    }
    const V3 e0{t.verts[1][0] - t.verts[0][0], t.verts[1][1] - t.verts[0][1],
                t.verts[1][2] - t.verts[0][2]};
    const V3 e1{t.verts[2][0] - t.verts[0][0], t.verts[2][1] - t.verts[0][1],
                t.verts[2][2] - t.verts[0][2]};
    V3 n{e0.y * e1.z - e0.z * e1.y, e0.z * e1.x - e0.x * e1.z, e0.x * e1.y - e0.y * e1.x};
    const float ln = std::sqrt(n.x * n.x + n.y * n.y + n.z * n.z);
    if (ln > 0.0f) { n.x /= ln; n.y /= ln; n.z /= ln; }
    t.normal = {{n.x, n.y, n.z}};
    const float s75 = std::sqrt(0.75f);
    for (int c = 0; c < 3; c++) {
        // QUAL-5 C4: braw = raw + 0.5 unclamped; single clamp after ch.
        const float base = 0.2820947917738781f * dc[c] + 0.5f;
        const float rgbs[3] = {std::max(base + ch[c], 0.0f),
                               std::max(base - 0.5f * ch[c] + s75 * ch[3 + c], 0.0f),
                               std::max(base - 0.5f * ch[c] - s75 * ch[3 + c], 0.0f)};
        for (int k = 0; k < 3; k++) {
            const float q = std::min(std::max(rgbs[k], 0.0f), 1.0f) * 255.0f;
            t.rgb[k][c] = static_cast<unsigned char>(std::lrint(q));
        }
    }
    return t;
}

}  // namespace ref

struct Soup {
    std::vector<float> means, quats, scales, dc, ch;
    int64_t num = 0;
};

static Soup make_soup(int64_t n, uint32_t seed) {
    std::mt19937 rng(seed);
    auto uf = [&](float lo, float hi) {
        return lo + (hi - lo) * (float)(rng() & 0xffffff) / 16777215.0f;
    };
    Soup s;
    s.num = n;
    s.means.resize((size_t)n * 3);
    s.quats.resize((size_t)n * 4);
    s.scales.resize((size_t)n * 3);
    s.dc.resize((size_t)n * 3);
    s.ch.resize((size_t)n * 6);
    for (int64_t i = 0; i < n; i++) {
        for (int k = 0; k < 3; k++) s.means[3 * i + k] = uf(-1.2f, 1.2f);
        s.means[3 * i + 2] = uf(-1.0f, 5.0f);
        float qn = 0.0f;
        for (int k = 0; k < 4; k++) {
            s.quats[4 * i + k] = uf(-1.0f, 1.0f);
            qn += s.quats[4 * i + k] * s.quats[4 * i + k];
        }
        if (qn < 1e-6f) s.quats[4 * i] = 1.0f;
        for (int k = 0; k < 2; k++) s.scales[3 * i + k] = uf(-2.2f, -0.8f);
        s.scales[3 * i + 2] = uf(-0.8f, 0.8f);
        for (int k = 0; k < 3; k++) s.dc[3 * i + k] = uf(-0.2f, 1.0f);
        for (int k = 0; k < 6; k++) s.ch[6 * i + k] = uf(-0.25f, 0.25f);
    }
    return s;
}

static bool close(float a, float b, float tol) { return std::fabs(a - b) <= tol; }

int main() {
    const Soup s = make_soup(200, 654321u);
    int64_t kept = -1;
    const MeshData soup = triangle_soup_to_mesh(
        s.means.data(), s.quats.data(), s.scales.data(), s.dc.data(),
        s.ch.data(), s.num, &kept);

    // 1. shape: one face per splat, three corners each, in order.
    check(kept == s.num, "shape: kept == num");
    check(soup.V.size() == (size_t)s.num * 3 && soup.F.size() == (size_t)s.num &&
              soup.N.size() == (size_t)s.num * 3 && soup.C.size() == (size_t)s.num * 3,
          "shape: V/F/N/C sizes");
    bool faces_consecutive = true;
    for (int64_t i = 0; i < s.num; i++)
        faces_consecutive = faces_consecutive &&
                            soup.F[(size_t)i][0] == 3 * i &&
                            soup.F[(size_t)i][1] == 3 * i + 1 &&
                            soup.F[(size_t)i][2] == 3 * i + 2;
    check(faces_consecutive, "shape: faces consecutive");

    // 2. geometry, normals and colours against the reference.
    double max_v = 0, max_n = 0;
    bool rgb_exact = true, normals_unit = true;
    for (int64_t i = 0; i < s.num; i++) {
        const ref::Tri t = ref::one(s.means.data() + 3 * i, s.quats.data() + 4 * i,
                                    s.scales.data() + 3 * i, s.dc.data() + 3 * i,
                                    s.ch.data() + 6 * i);
        for (int k = 0; k < 3; k++) {
            for (int c = 0; c < 3; c++) {
                max_v = std::max(max_v, (double)std::fabs(soup.V[3 * i + k][c] - t.verts[k][c]));
                max_n = std::max(max_n, (double)std::fabs(soup.N[3 * i + k][c] - t.normal[c]));
                rgb_exact = rgb_exact && soup.C[3 * i + k][c] == t.rgb[k][c];
            }
            const float ln = std::sqrt(
                soup.N[3 * i + k][0] * soup.N[3 * i + k][0] +
                soup.N[3 * i + k][1] * soup.N[3 * i + k][1] +
                soup.N[3 * i + k][2] * soup.N[3 * i + k][2]);
            normals_unit = normals_unit && close(ln, 1.0f, 1e-5f);
        }
    }
    check(max_v <= 2e-5, "reference: corners match (max " + std::to_string(max_v) + ")");
    check(max_n <= 2e-5, "reference: normals match (max " + std::to_string(max_n) + ")");
    check(rgb_exact, "reference: vertex colours quantise identically");
    check(normals_unit, "reference: face normals are unit length");

    // 3. non-finite rows drop, and the rest keeps its order.
    Soup dirty = s;
    dirty.means[3 * 7 + 2] = std::nanf("");
    dirty.ch[6 * 23 + 4] = std::numeric_limits<float>::infinity();
    int64_t dirty_kept = -1;
    const MeshData dropped = triangle_soup_to_mesh(
        dirty.means.data(), dirty.quats.data(), dirty.scales.data(),
        dirty.dc.data(), dirty.ch.data(), dirty.num, &dirty_kept);
    check(dirty_kept == s.num - 2, "drop: two non-finite rows removed");
    check(dropped.V.size() == (size_t)dirty_kept * 3 &&
              dropped.F.size() == (size_t)dirty_kept,
          "drop: sizes follow the kept count");
    bool order_ok = true;
    int64_t w = 0;
    for (int64_t i = 0; i < s.num; i++) {
        if (i == 7 || i == 23) continue;
        const ref::Tri t = ref::one(s.means.data() + 3 * i, s.quats.data() + 4 * i,
                                    s.scales.data() + 3 * i, s.dc.data() + 3 * i,
                                    s.ch.data() + 6 * i);
        for (int k = 0; k < 3; k++)
            order_ok = order_ok &&
                       close(dropped.V[3 * w + k][0], t.verts[k][0], 2e-5f) &&
                       close(dropped.V[3 * w + k][1], t.verts[k][1], 2e-5f) &&
                       close(dropped.V[3 * w + k][2], t.verts[k][2], 2e-5f);
        w++;
    }
    check(order_ok, "drop: kept rows keep their order");

    // 4. the written PLY reads back through the mesh reader.
    const fs::path dir = fs::temp_directory_path() /
                         ("triangle_soup_test_" +
                          std::to_string(std::random_device{}()));
    fs::create_directories(dir);
    const std::string base = (dir / "soup").string();
    MeshFormatSpec spec;
    spec.fmt = "ply";
    write_mesh(soup, MeshColorMode::Vertex, spec, base, /*verbose=*/false);
    const std::string ply = base + ".ply";
    check(ply_is_mesh(ply), "round trip: ply_is_mesh");
    MeshData reread;
    std::string err;
    check(read_mesh(ply, reread, err), "round trip: read_mesh (" + err + ")");
    bool rt_v = reread.V.size() == soup.V.size();
    for (size_t i = 0; rt_v && i < soup.V.size(); i++)
        for (int c = 0; c < 3; c++)
            rt_v = rt_v && close(reread.V[i][c], soup.V[i][c], 2e-5f);
    bool rt_f = reread.F == soup.F;
    bool rt_c = reread.C == soup.C;
    check(rt_v && rt_f && rt_c, "round trip: V/F/C survive the PLY");

    // 5. determinism and the empty soup.
    int64_t kept2 = -1;
    const MeshData again = triangle_soup_to_mesh(
        s.means.data(), s.quats.data(), s.scales.data(), s.dc.data(),
        s.ch.data(), s.num, &kept2);
    check(kept2 == kept && again.V == soup.V && again.F == soup.F &&
              again.C == soup.C,
          "determinism: two calls agree");
    int64_t none = -1;
    const MeshData empty = triangle_soup_to_mesh(nullptr, nullptr, nullptr,
                                                 nullptr, nullptr, 0, &none);
    check(none == 0 && empty.V.empty() && empty.F.empty(), "empty: zero kept");

    std::error_code ec;
    fs::remove_all(dir, ec);
    std::printf(g_failures ? "triangle_soup_test: %d check(s) FAILED\n"
                           : "triangle_soup_test: PASSED\n",
                g_failures);
    return g_failures ? 1 : 0;
}