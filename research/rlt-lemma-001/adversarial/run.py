#!/usr/bin/env python3
"""RLT-LEMMA-001E adversarial runner.

Usage: run.py FC_CHECKOUT OMA_WORKTREE OUT.json [--skip-upstream]

Reads the pre-registered adversarial/mutations.json, applies each mutation to a fresh copy of its base
file, runs the named checks, and records observed versus expected outcomes. Nothing is edited in place.
Exit 0 when every run check completed (matches and mismatches are both reported; a mismatch is a
finding, kept as observed).
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

PKG = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STD = {"propext", "Classical.choice", "Quot.sound"}


def axioms_ok(text):
    found = re.findall(r"depends on axioms: \[([^\]]*)\]", text)
    if not found:
        return None
    return all(set(a.strip() for a in f.split(",") if a.strip()) <= STD for f in found)


def classify(rc, text):
    if rc != 0 or re.search(r":\d+:\d+: error", text):
        return "REJECT_COMPILE"
    ok = axioms_ok(text)
    if ok is None:
        return "REJECT_COMPILE"
    return "ACCEPT" if ok else "REJECT_AXIOMS"


def mutate(src, m):
    if m.get("find") is None:
        return src
    n = src.count(m["find"])
    if n == 0 or (n > 1 and not m.get("all")):
        raise SystemExit(f"{m['id']}: anchor occurs {n} times")
    return src.replace(m["find"], m["replace"])


def lean_core(path):
    p = subprocess.run(["lean", path], capture_output=True, text=True, timeout=900)
    return classify(p.returncode, p.stdout + p.stderr), (p.stdout + p.stderr)[-600:]


def correspondence(fc, harness_path, tmpdir):
    out = os.path.join(tmpdir, "Corr.lean")
    subprocess.run([sys.executable, "-I", os.path.join(PKG, "lean", "make_correspondence.py"), harness_path, out], check=True)
    p = subprocess.run(["lake", "env", "lean", out], cwd=fc, capture_output=True, text=True, timeout=1800)
    text = p.stdout + p.stderr
    return classify(p.returncode, text), text[-600:]


def upstream(fc, wt, cand, tmpdir):
    v = os.path.join(tmpdir, "verdict.json")
    subprocess.run([os.path.join(PKG, "scripts", "upstream_check.sh"), wt, fc, cand, v],
                   capture_output=True, text=True, timeout=3000)
    d = json.load(open(v))
    return ("ACCEPT" if d["verdict"] == "accepted" else "REJECT_GUARD"), d["reason"][:300]


def provenance(case, tmpdir):
    src = os.path.join(PKG, "..", "..", "activity", "oeis-a026225", "replacement")
    d = os.path.join(tmpdir, "replacement")
    shutil.copytree(src, d)
    args = [sys.executable, "-I", os.path.join(PKG, "scripts", "provenance_check.py"), d]
    if case == "P01":
        p = os.path.join(d, "oeis-a026225.lean"); b = open(p, "rb").read()
        open(p, "wb").write(b.replace(b"Adapted from", b"adapted from", 1))
    elif case == "P02":
        p = os.path.join(d, "README.md"); t = open(p, encoding="utf-8").read()
        open(p, "w", encoding="utf-8").write(t.replace("SHA-256 `9e23", "SHA-256 `9e24", 1))
    elif case == "P03":
        p = os.path.join(d, "core-check.txt"); t = open(p, encoding="utf-8").read()
        open(p, "w", encoding="utf-8").write(t.replace("Quot.sound]", "Quot.sound, sorryAx]"))
    elif case == "P04":
        pkg = os.path.join(tmpdir, "pkg"); os.makedirs(pkg)
        for name in ("a.txt", "b.txt"):
            open(os.path.join(pkg, name), "w").write(name)
        with open(os.path.join(pkg, "MANIFEST.sha256"), "w") as f:
            for name in ("a.txt", "b.txt"):
                f.write(hashlib.sha256(name.encode()).hexdigest() + "  " + name + "\n")
        open(os.path.join(pkg, "b.txt"), "w").write("b.txt changed")
        args += ["--manifest", pkg]
    p = subprocess.run(args, capture_output=True, text=True)
    return json.loads(p.stdout)["verdict"], p.stdout[-400:]


def main():
    fc, wt, out = sys.argv[1:4]
    skip_up = "--skip-upstream" in sys.argv
    spec = json.load(open(os.path.join(PKG, "adversarial", "mutations.json"), encoding="utf-8"))
    harness = open(os.path.join(PKG, "sources", "proofs", "core-harness-lemmapilot.lean"), encoding="utf-8").read()
    repl = open(os.path.join(PKG, "sources", "proofs", "replacement-lemmapilot.lean"), encoding="utf-8").read()
    results = []
    for m in spec["harness_mutations"]:
        with tempfile.TemporaryDirectory() as td:
            hp = os.path.join(td, "Harness.lean")
            open(hp, "w", encoding="utf-8").write(mutate(harness, m))
            obs, logs = {}, {}
            obs["lean_core"], logs["lean_core"] = lean_core(hp)
            obs["correspondence"], logs["correspondence"] = correspondence(fc, hp, td)
            results.append({"id": m["id"], "class": m["class"], "desc": m["desc"], "expected": m["expect"],
                            "observed": obs, "match": obs == m["expect"], "log_tail": logs})
            print(m["id"], obs, "match" if obs == m["expect"] else "MISMATCH", flush=True)
    for m in spec["upstream_mutations"]:
        if skip_up:
            results.append({"id": m["id"], "expected": m["expect"], "observed": {"upstream_checker": "NOT_RUN"}, "match": None})
            continue
        with tempfile.TemporaryDirectory() as td:
            cp = os.path.join(td, "oeis-a026225.lean")
            open(cp, "w", encoding="utf-8").write(mutate(repl, m))
            o, log = upstream(fc, wt, cp, td)
            obs = {"upstream_checker": o}
            results.append({"id": m["id"], "class": m["class"], "desc": m["desc"], "expected": m["expect"],
                            "observed": obs, "match": obs == m["expect"], "log_tail": {"upstream_checker": log}})
            print(m["id"], obs, "match" if obs == m["expect"] else "MISMATCH", flush=True)
    for m in spec["provenance_mutations"]:
        with tempfile.TemporaryDirectory() as td:
            o, log = provenance(m["id"], td)
            obs = {"provenance": o}
            results.append({"id": m["id"], "class": m["class"], "desc": m["desc"], "expected": m["expect"],
                            "observed": obs, "match": obs == m["expect"], "log_tail": {"provenance": log}})
            print(m["id"], obs, "match" if obs == m["expect"] else "MISMATCH", flush=True)
    summary = {"total": len(results), "matched": sum(1 for r in results if r["match"] is True),
               "mismatched": [r["id"] for r in results if r["match"] is False],
               "not_run": [r["id"] for r in results if r["match"] is None]}
    json.dump({"preregistration_sha256": hashlib.sha256(open(os.path.join(PKG, "adversarial", "mutations.json"), "rb").read()).hexdigest(),
               "summary": summary, "results": results}, open(out, "w"), indent=2, ensure_ascii=False)
    print(json.dumps(summary))


if __name__ == "__main__":
    main()
