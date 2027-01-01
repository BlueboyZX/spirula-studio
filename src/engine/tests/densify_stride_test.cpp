// densify_stride_test -- Pass-1<->Pass-2 stride invariant for the
// EngineDensify.cpp densify channels (relocate + add): every Pass-2 corner
// read must land on a Pass-1-written slot. Pins the probe-9 defect class
// (steered read at parent-count stride hitting never-written slots under
// duplicate-parent dedup; knob-lane fix EngineDensify.cpp 28194116) and
// demonstrates the guard catches it: RED on the buggy replica, GREEN on the
// PR-lane and fixed formulas. Host-only integer math; no device. Standalone:
//   g++ -std=c++17 -O2 densify_stride_test.cpp -o /tmp/dst && /tmp/dst
// Exit code 0 = all checks pass, 1 = a check failed.

#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>

namespace {

int g_failures = 0;

void expect(bool ok, const std::string& what) {
    std::printf("%s  %s\n", ok ? "ok  " : "BAD ", what.c_str());
    if (!ok) g_failures++;
}

// Pass-1 writes corner b of parent slot k at slot b*stride_w + k, b in [0,3),
// k in [0, n_par). PR lane: n_par == stride_w (every slot written). The
// knob branch's dedup (n_par < stride_w) leaves b*stride_w+[n_par, stride_w).
bool slot_written(int64_t idx, int64_t stride_w, int64_t n_par) {
    return idx / stride_w < 3 && idx % stride_w < n_par;
}

// Pass-2 read formulas: replicas of the product index math. relocate PR lane
// (EngineDensify.cpp relocate Pass-2): dead row i takes corner (i / ns) of
// parent sampled[i % ns].
int64_t read_relocate_pr_lane(int64_t i, int64_t ns) {
    return (i / ns) * ns + (i % ns);
}

// relocate, knob branch buggy replica (a46bddb2 :986-987): steered read at
// the parent-count stride pmod = n_par.
int64_t read_relocate_buggy(int64_t i, int64_t pmod) {
    return (i / pmod) * pmod + (i % pmod);
}

// relocate, knob branch fixed replica (28194116): read at the Pass-1 store
// stride; the parent cycling i % pmod is unchanged.
int64_t read_relocate_fixed(int64_t i, int64_t pmod, int64_t ns) {
    return (i / pmod) * ns + (i % pmod);
}

// add channel (EngineDensify.cpp add Pass-2): tail row j takes corner
// (j / n_gs) of parent sampled[j % n_gs]; n_gs stride both sides.
int64_t read_add(int64_t j, int64_t n_gs) {
    return (j / n_gs) * n_gs + (j % n_gs);
}

struct CheckResult {
    int64_t never_written = 0;  // reads on slots Pass-1 never wrote
    int64_t out_of_range = 0;   // reads outside corners [0, 3 * stride_w)
    int64_t dup_reads = 0;      // two rows reading the same slot
    std::vector<int64_t> bad_i; // first offending loop indices (up to 4)
    bool fires() const { return never_written || out_of_range || dup_reads; }
};

// Every read must land on a Pass-1-written slot, in range, injectively; the
// degenerate branch is then reachable ONLY via a genuine row_from_verts
// failure. A never-written read is the stride-error signature (probe-9).
CheckResult check_reads(const std::vector<int64_t>& reads, int64_t stride_w,
                        int64_t n_par, int64_t corners_size) {
    CheckResult r;
    std::vector<char> seen((size_t)corners_size, 0);
    for (size_t i = 0; i < reads.size(); ++i) {
        const int64_t idx = reads[i];
        bool bad = false;
        if (idx < 0 || idx >= corners_size) {
            r.out_of_range++;
            bad = true;
        } else if (!slot_written(idx, stride_w, n_par)) {
            r.never_written++;
            bad = true;
        } else if (seen[(size_t)idx]) {
            r.dup_reads++;
            bad = true;
        } else {
            seen[(size_t)idx] = 1;
        }
        if (bad && r.bad_i.size() < 4) r.bad_i.push_back((int64_t)i);
    }
    return r;
}

// ns = (n_dead + 2) / 3 with n_dead >= 1 (n_dead == 0 never enters the
// channel). No dedup on the PR lane: reads are the identity on [0, n_dead),
// a subset of the [0, 3*ns) envelope Pass-1 writes.
void case_relocate_pr_lane() {
    int64_t bad_combos = 0;
    for (int64_t n_dead = 1; n_dead <= 512; ++n_dead) {
        const int64_t ns = (n_dead + 2) / 3;
        std::vector<int64_t> reads((size_t)n_dead);
        for (int64_t i = 0; i < n_dead; ++i)
            reads[(size_t)i] = read_relocate_pr_lane(i, ns);
        const CheckResult r = check_reads(reads, ns, ns, 3 * ns);
        bool identity = true;
        for (int64_t i = 0; i < n_dead; ++i)
            if (reads[(size_t)i] != i) identity = false;
        if (r.fires() || !identity) bad_combos++;
    }
    expect(bad_combos == 0,
           "relocate PR-lane: read idx == i (identity), written-slot + "
           "injective + in-range for every n_dead in [1, 512]");
}

// The [0, 3*n_gs) tail rows read the identity over exactly the written
// envelope (n_gs stride both sides).
void case_add_channel() {
    int64_t bad_combos = 0;
    for (int64_t n_gs = 1; n_gs <= 512; ++n_gs) {
        std::vector<int64_t> reads((size_t)(3 * n_gs));
        for (int64_t j = 0; j < 3 * n_gs; ++j)
            reads[(size_t)j] = read_add(j, n_gs);
        const CheckResult r = check_reads(reads, n_gs, n_gs, 3 * n_gs);
        bool identity = true;
        for (int64_t j = 0; j < 3 * n_gs; ++j)
            if (reads[(size_t)j] != j) identity = false;
        if (r.fires() || !identity) bad_combos++;
    }
    expect(bad_combos == 0,
           "add channel: read idx == j over the full [0, 3*n_gs) written "
           "range for every n_gs in [1, 512]");
}

void case_buggy_replica_red() {
    // Concrete churn case: n_dead=10 gives ns=4; dedup to n_par=3 leaves
    // n_fill = min(10, 9) = 9 rows to fill at the buggy read stride.
    const int64_t n_dead = 10, ns = 4, n_par = 3;
    const int64_t n_fill = n_dead < 3 * n_par ? n_dead : 3 * n_par;
    std::vector<int64_t> reads((size_t)n_fill);
    for (int64_t i = 0; i < n_fill; ++i)
        reads[(size_t)i] = read_relocate_buggy(i, n_par);
    const CheckResult r = check_reads(reads, ns, n_par, 3 * ns);
    std::printf("demo  RED   buggy replica (n_dead=%lld, ns=%lld, n_par=%lld): "
                "%lld never-written reads (i=%lld, %lld) -- the guard catches "
                "the probe-9 defect\n",
                (long long)n_dead, (long long)ns, (long long)n_par,
                (long long)r.never_written,
                r.bad_i.size() > 0 ? (long long)r.bad_i[0] : -1LL,
                r.bad_i.size() > 1 ? (long long)r.bad_i[1] : -1LL);
    expect(r.never_written == 2 && r.bad_i.size() == 2 &&
               r.bad_i[0] == 3 && r.bad_i[1] == 7,
           "buggy replica RED: exactly the two never-written reads i=3, i=7 "
           "are detected (n_dead=10, ns=4, n_par=3)");

    // Sweep: the guard fires exactly when dedup shrinks the parent count
    // below the store stride AND more rows fill than there are parents
    // (steered n_fill = min(n_dead, 3*n_par) > n_par  <=>  n_dead > n_par).
    int64_t missed = 0, false_positives = 0;
    for (int64_t n_dead = 1; n_dead <= 256; ++n_dead) {
        const int64_t ns = (n_dead + 2) / 3;
        for (int64_t n_par = 1; n_par <= ns; ++n_par) {
            const int64_t fill = n_dead < 3 * n_par ? n_dead : 3 * n_par;
            std::vector<int64_t> sweep((size_t)fill);
            for (int64_t i = 0; i < fill; ++i)
                sweep[(size_t)i] = read_relocate_buggy(i, n_par);
            const CheckResult r2 = check_reads(sweep, ns, n_par, 3 * ns);
            const bool should_fire = n_par < ns && n_dead > n_par;
            if (should_fire && !r2.fires()) missed++;
            if (!should_fire && r2.fires()) false_positives++;
        }
    }
    expect(missed == 0,
           "buggy replica RED sweep: never misses a dedup combo that reads "
           "past the written parents (n_dead 1..256 x n_par 1..ns)");
    expect(false_positives == 0,
           "buggy replica sweep: no false positives -- knob-OFF (n_par == ns) "
           "and n_fill <= n_par stay clean (KNOB-OFF-SAFE)");
}

void case_fixed_knob_green() {
    int64_t violations = 0;
    for (int64_t n_dead = 1; n_dead <= 256; ++n_dead) {
        const int64_t ns = (n_dead + 2) / 3;
        for (int64_t n_par = 1; n_par <= ns; ++n_par) {
            const int64_t fill = n_dead < 3 * n_par ? n_dead : 3 * n_par;
            std::vector<int64_t> reads((size_t)fill);
            for (int64_t i = 0; i < fill; ++i)
                reads[(size_t)i] = read_relocate_fixed(i, n_par, ns);
            const CheckResult r = check_reads(reads, ns, n_par, 3 * ns);
            if (r.fires()) violations++;
        }
    }
    std::printf("demo  GREEN fixed knob formula (b*ns + i%%pmod): 0 violations "
                "across the full dedup sweep (n_dead 1..256 x n_par 1..ns)\n");
    expect(violations == 0,
           "fixed knob formula GREEN: reads always land on written slots, "
           "injective, in range -- dedup included");
}

// pmod == ns collapses all three formulas onto the PR-lane read: the stride
// fix is a no-op outside the dedup/churn case (28194116 commit message).
void case_knob_off_identity() {
    int64_t diffs = 0;
    for (int64_t n_dead = 1; n_dead <= 256; ++n_dead) {
        const int64_t ns = (n_dead + 2) / 3;
        for (int64_t i = 0; i < n_dead; ++i) {
            if (read_relocate_buggy(i, ns) != read_relocate_pr_lane(i, ns))
                diffs++;
            if (read_relocate_fixed(i, ns, ns) != read_relocate_pr_lane(i, ns))
                diffs++;
        }
    }
    std::printf("demo  GREEN knob-OFF identity: pmod == ns => buggy == fixed == "
                "PR-lane formula (0 diffs over n_dead 1..256)\n");
    expect(diffs == 0,
           "knob-OFF (pmod == ns): all three formulas coincide -- the stride "
           "fix changes nothing outside the dedup/churn case");
}

// ok[] is assigned by Pass-1 for exactly the written slots; a read there
// misses only when row_from_verts genuinely fails. Never-written reads are
// the stride-error path into the degenerate branch (parent full-extent row).
void case_degenerate_reachability() {
    const int64_t n_dead = 10, ns = 4, n_par = 3;
    const int64_t n_fill = n_dead < 3 * n_par ? n_dead : 3 * n_par;
    std::vector<int64_t> buggy((size_t)n_fill), fixed((size_t)n_fill);
    for (int64_t i = 0; i < n_fill; ++i) {
        buggy[(size_t)i] = read_relocate_buggy(i, n_par);
        fixed[(size_t)i] = read_relocate_fixed(i, n_par, ns);
    }
    const CheckResult rb = check_reads(buggy, ns, n_par, 3 * ns);
    const CheckResult rf = check_reads(fixed, ns, n_par, 3 * ns);
    expect(rb.never_written == 2 && rf.never_written == 0,
           "degenerate branch: buggy stride induces 2 false ok[] misses "
           "(stride error); the fixed stride induces none (genuine "
           "row_from_verts failures only)");
}

}  // namespace

int main() {
    case_relocate_pr_lane();
    case_add_channel();
    case_buggy_replica_red();
    case_fixed_knob_green();
    case_knob_off_identity();
    case_degenerate_reachability();
    std::printf("%s\n", g_failures ? "FAILED" : "all passed");
    return g_failures ? 1 : 0;
}