// triangle_ply_test.cpp -- the triangle splat PLY round trip (TS-6): a
// triangle-tagged file writes and reads back tensor-identical, the tag and
// row width are what the writer promises, non-Ply formats refuse, and the
// attribute guards fire. Distributions are triangle_parity's, so the fixture
// doubles as a smoke test of the attribute ranges. Run: ./triangle_ply_test.

#include "checkpoint/SplatFormats.h"
#include "checkpoint/SplatPly.h"

#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <random>
#include <string>
#include <vector>

namespace fs = std::filesystem;
using namespace spirula;

static int g_failures = 0;

static void check(bool ok, const std::string& what) {
    std::printf("%s %s\n", ok ? "ok  " : "FAIL", what.c_str());
    if (!ok) g_failures++;
}

// The exception's message, or "" when fn returns.
template <class F>
static std::string throw_what(F fn) {
    try { fn(); return {}; }
    catch (const std::exception& e) { return e.what(); }
}

static SplatCloud make_triangle_cloud(int64_t n, uint32_t seed) {
    std::mt19937 rng(seed);
    auto uf = [&](float lo, float hi) {
        return lo + (hi - lo) * (float)(rng() & 0xffffff) / 16777215.0f;
    };
    SplatCloud c;
    c.num = n;
    c.primitive = "triangle";
    for (int64_t i = 0; i < n; i++) {
        for (int k = 0; k < 3; k++) c.means.push_back(uf(-1.2f, 1.2f));
        c.means.back() = uf(-1.0f, 5.0f);
        float qn = 0.0f;
        for (int k = 0; k < 4; k++) {
            c.quats.push_back(uf(-1.0f, 1.0f));
            qn += c.quats.back() * c.quats.back();
        }
        if (qn < 1e-6f) c.quats[0] = 1.0f;
        for (int k = 0; k < 2; k++) c.scales.push_back(uf(-2.2f, -0.8f));
        c.scales.push_back(uf(-0.8f, 0.8f));
        c.opacities.push_back(0.0f);  // unused by the triangle path
        for (int k = 0; k < 3; k++) c.features_dc.push_back(uf(-0.2f, 1.0f));
        c.hardness.push_back(uf(0.35f, 0.99f));
        c.hardness.push_back(uf(0.0f, 0.85f));
        for (int k = 0; k < 6; k++) c.ch_coeffs.push_back(uf(-0.25f, 0.25f));
    }
    return c;
}

int main() {
    const fs::path dir = fs::temp_directory_path() /
                         ("triangle_ply_test_" +
                          std::to_string(std::random_device{}()));
    fs::create_directories(dir);
    const SplatCloud c = make_triangle_cloud(64, 20261228u);
    const std::string ply = (dir / "splat.ply").string();

    // 1. round trip: every tensor value identical.
    SplatWriteOptions wo;
    write_splat(c, ply, wo);
    const SplatCloud back = read_splat_ply(ply);
    check(back.num == c.num, "round trip: num");
    check(back.primitive == "triangle", "round trip: primitive tag");
    check(back.means == c.means && back.quats == c.quats && back.scales == c.scales,
          "round trip: means/quats/scales identical");
    check(back.features_dc == c.features_dc, "round trip: features_dc identical");
    check(back.hardness == c.hardness && back.ch_coeffs == c.ch_coeffs,
          "round trip: hardness/ch_coeffs identical");

    // 2. tag: the file says triangle, however it is asked.
    check(is_splat_ply(ply), "tag: is_splat_ply");
    check(splat_file_info(ply).primitive == "triangle", "tag: splat_file_info");
    std::ifstream h(ply, std::ios::binary);
    std::string line;
    bool tagged = false;
    while (std::getline(h, line) && line != "end_header")
        if (line.find("comment SplatRenderMode: triangle") == 0) tagged = true;
    check(tagged, "tag: header comment present");

    // 3. row width: triangle adds hardness_0..1 + ch_coeffs_0..5.
    check(splat_ply_row_floats({0, 0}, "triangle") ==
              splat_ply_row_floats({0, 0}) + 8,
          "row width: triangle adds 8 floats");

    // 4. non-Ply formats refuse, as the 2dgs/mip tags do.
    for (SplatFormat f : {SplatFormat::CompressedPly, SplatFormat::Spz,
                          SplatFormat::Glb, SplatFormat::Sog, SplatFormat::Usd}) {
        SplatWriteOptions o;
        o.format = f;
        const std::string why =
            throw_what([&] { write_splat(c, (dir / "refuse.bin").string(), o); });
        check(why.find("cannot store triangle splats") != std::string::npos,
              std::string("refusal: ") + splat_format_name(f));
    }

    // 5. a triangle cloud without the attributes is refused, not written short.
    SplatCloud noattr = c;
    noattr.hardness.clear();
    check(throw_what([&] { write_splat(noattr, (dir / "noattr.ply").string(), wo); })
              .find("too small") != std::string::npos,
          "guard: missing hardness refused");
    noattr = c;
    noattr.ch_coeffs.clear();
    check(!throw_what([&] { write_splat(noattr, (dir / "noattr2.ply").string(), wo); }).empty(),
          "guard: missing ch_coeffs refused");

    // 6. columns without the tag: picked up, primitive stays "".
    std::ifstream in(ply, std::ios::binary);
    const std::string all((std::istreambuf_iterator<char>(in)),
                          std::istreambuf_iterator<char>());
    const std::string tag_line = "comment SplatRenderMode: triangle\n";
    const size_t at = all.find(tag_line);
    check(at != std::string::npos, "untagged: comment line found");
    const std::string untagged = (dir / "untagged.ply").string();
    {
        std::ofstream o(untagged, std::ios::binary);
        o << all.substr(0, at) << all.substr(at + tag_line.size());
    }
    const SplatCloud ub = read_splat_ply(untagged);
    check(ub.primitive.empty(), "untagged: primitive stays empty");
    check(ub.hardness == c.hardness && ub.ch_coeffs == c.ch_coeffs,
          "untagged: columns still picked up");

    // 7. tag without columns: refused, not silently dropped.
    std::string notag = all;
    for (const char* prop : {"property float hardness_0\n", "property float hardness_1\n",
                             "property float ch_coeffs_0\n", "property float ch_coeffs_1\n",
                             "property float ch_coeffs_2\n", "property float ch_coeffs_3\n",
                             "property float ch_coeffs_4\n", "property float ch_coeffs_5\n"}) {
        const size_t p = notag.find(prop);
        if (p != std::string::npos) notag.erase(p, std::string(prop).size());
    }
    const std::string bare = (dir / "bare.ply").string();
    {
        std::ofstream o(bare, std::ios::binary);
        o << notag;
    }
    check(throw_what([&] { read_splat_ply(bare); })
              .find("missing hardness/ch_coeffs") != std::string::npos,
          "guard: tagged file without columns refused");

    // 8. keep mask: dropped rows stay dropped, attributes follow their row.
    std::vector<uint8_t> keep((size_t)c.num, 0);
    for (int64_t i = 0; i < c.num; i += 2) keep[(size_t)i] = 1;
    const std::string kept_ply = (dir / "kept.ply").string();
    write_splat_ply(c, kept_ply, keep.data());
    const SplatCloud kb = read_splat_ply(kept_ply);
    check(kb.num == (c.num + 1) / 2, "keep: count");
    bool kept_ok = kb.hardness.size() == (size_t)kb.num * 2 &&
                   kb.ch_coeffs.size() == (size_t)kb.num * 6;
    for (int64_t i = 0, k = 0; i < c.num && k < kb.num; i += 2, k++)
        kept_ok = kept_ok &&
                  kb.hardness[(size_t)k * 2] == c.hardness[(size_t)i * 2] &&
                  kb.ch_coeffs[(size_t)k * 6] == c.ch_coeffs[(size_t)i * 6];
    check(kept_ok, "keep: attributes follow their row");

    // 9. y_up: the frame undo never touches the triangle attributes.
    SplatWriteOptions yup;
    yup.y_up = true;
    const std::string y_ply = (dir / "yup.ply").string();
    write_splat(c, y_ply, yup);
    check(splat_ply_y_up(y_ply), "y_up: tag written");
    const SplatCloud yb = read_splat_ply(y_ply);
    check(yb.hardness == c.hardness && yb.ch_coeffs == c.ch_coeffs,
          "y_up: attributes untouched by the frame undo");

    // 10. chunked reads carry the attributes too.
    int64_t seen = 0;
    std::vector<float> hardness_acc;
    read_splat_ply_chunks(ply, 16, [&](const SplatCloud& rows, int64_t, int64_t) {
        seen += rows.num;
        hardness_acc.insert(hardness_acc.end(), rows.hardness.begin(),
                            rows.hardness.end());
    });
    check(seen == c.num && hardness_acc == c.hardness,
          "chunks: attributes reassemble");

    std::error_code ec;
    fs::remove_all(dir, ec);
    std::printf(g_failures ? "triangle_ply_test: %d check(s) FAILED\n"
                           : "triangle_ply_test: PASSED\n",
                g_failures);
    return g_failures ? 1 : 0;
}