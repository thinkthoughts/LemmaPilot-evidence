#!/usr/bin/env python3
"""RLT-LEMMA-001 proof-compression measurements (001D).

Usage: measure.py FC_CHECKOUT PROOF_DIR PROOFLEN_PY OUT.json [RUNS]

For each candidate in PROOF_DIR (original-c7adc2f8, replacement-lemmapilot, upstream-main-92899a75):
  * upstream size metric: PROOFLEN_PY (tools/prooflen.py at the registered upstream commit),
  * raw characters, bytes, lines, non-blank lines, theorem/lemma declarations,
  * Lean profiler categories (`-Dprofiler=true`), RUNS repetitions, median reported,
  * kernel checking: profiler "type checking" category, and the wall-time difference
    against a run with `-Ddebug.skipKernelTC=true`,
  * peak resident memory of the lean process (includes loading Mathlib),
  * proof-term size: compression/measure_tail.lean appended (tree size, allocated objects).
Runs `lake env lean` inside FC_CHECKOUT, whose lakefile must already expose OMAStatements
(tools/check.sh adds it on its first run).
"""
import json, os, re, resource, statistics, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
NAMES = ["original-c7adc2f8", "replacement-lemmapilot", "upstream-main-92899a75"]
UNITS = {"ms": 1e-3, "s": 1.0, "us": 1e-6, "μs": 1e-6, "ns": 1e-9}


WRAP = ("import resource,subprocess,sys;"
        "r=subprocess.run(sys.argv[1:]).returncode;"
        "sys.stderr.write('RLT_RSS_KB=%d\\n'%resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss);"
        "sys.exit(r)")


def run_lean(fc, path, *opts):
    """Each run in a fresh wrapper process, so peak RSS is that run's own."""
    t = time.time()
    p = subprocess.run([sys.executable, "-I", "-c", WRAP, "lake", "env", "lean", *opts, path],
                       cwd=fc, capture_output=True, text=True)
    wall = time.time() - t
    m = re.search(r"RLT_RSS_KB=(\d+)", p.stderr)
    return p, wall, int(m.group(1)) / 1024 if m else None


def profile(text):
    cats = {}
    for line in text.splitlines():
        m = re.match(r"\t(.+?) ([0-9.]+)(ms|s|us|μs|ns)$", line)
        if m:
            cats[m.group(1)] = float(m.group(2)) * UNITS[m.group(3)]
    return cats


def static(path, prooflen):
    src = open(path, encoding="utf-8").read()
    pl = int(subprocess.run([sys.executable, "-I", prooflen, path], capture_output=True, text=True).stdout)
    return {
        "upstream_prooflen": pl,
        "characters": len(src),
        "bytes": len(src.encode()),
        "lines": src.count("\n"),
        "nonblank_lines": sum(1 for l in src.splitlines() if l.strip()),
        "theorem_declarations": len(re.findall(r"^\s*(?:private\s+)?(?:theorem|lemma)\s", src, re.M)),
        "have_statements": len(re.findall(r"\bhave\b", src)),
        "omega_calls": len(re.findall(r"\bomega\b", src)),
        "imports": re.findall(r"^import\s+(\S+)", src, re.M),
    }


def main():
    fc, pdir, prooflen, out = sys.argv[1:5]
    runs = int(sys.argv[5]) if len(sys.argv) > 5 else 3
    tail = open(os.path.join(HERE, "measure_tail.lean"), encoding="utf-8").read()
    res = {"runs": runs, "candidates": {}}
    for n in NAMES:
        path = os.path.join(pdir, n + ".lean")
        rec = static(path, prooflen)
        profs, walls, nokernel = [], [], []
        for _ in range(runs):
            p, w, _ = run_lean(fc, path, "-Dprofiler=true", "-Dprofiler.threshold=100000")
            assert p.returncode == 0, p.stdout[-2000:]
            profs.append(profile(p.stdout + p.stderr))
            walls.append(w)
            p2, w2, _ = run_lean(fc, path, "-Ddebug.skipKernelTC=true")
            assert p2.returncode == 0
            nokernel.append(w2)
        cats = sorted({k for pr in profs for k in pr})
        rec["profile_median_seconds"] = {k: round(statistics.median(pr.get(k, 0.0) for pr in profs), 4) for k in cats}
        total = [sum(v for k, v in pr.items() if k != "import") for pr in profs]
        rec["profile_total_excluding_import_median_s"] = round(statistics.median(total), 3)
        rec["kernel_type_checking_median_s"] = round(statistics.median(pr.get("type checking", 0.0) for pr in profs), 3)
        rec["wall_median_s"] = round(statistics.median(walls), 2)
        rec["wall_skipKernelTC_median_s"] = round(statistics.median(nokernel), 2)
        tmp = f"/tmp/rlt-lemma-measure-{n}.lean"
        open(tmp, "w", encoding="utf-8").write(open(path, encoding="utf-8").read() + "\n" + tail)
        p, w, rss = run_lean(fc, tmp)
        m = re.search(r"RLT_MEASURE (.*)", p.stdout)
        rec["proof_term"] = dict(kv.split("=") for kv in m.group(1).split()) if m else {"error": p.stdout[-500:]}
        rec["peak_rss_mb_including_mathlib"] = round(rss, 1) if rss else None
        res["candidates"][n] = rec
    o, r = res["candidates"][NAMES[0]], res["candidates"][NAMES[1]]
    res["reduction_replacement_vs_original_prooflen"] = round(1 - r["upstream_prooflen"] / o["upstream_prooflen"], 4)
    res["reduction_replacement_vs_original_characters"] = round(1 - r["characters"] / o["characters"], 4)
    json.dump(res, open(out, "w"), indent=2)
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
