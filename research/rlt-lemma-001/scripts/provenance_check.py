#!/usr/bin/env python3
"""RLT-LEMMA-001 provenance / evidence-manifest check.

Usage: provenance_check.py REPLACEMENT_DIR [--manifest PACKAGE_DIR]

REPLACEMENT_DIR is activity/oeis-a026225/replacement (or a mutated copy of it). Checks:
  E1  SHA-256 of oeis-a026225.lean equals the registered digest (sources/registry.json),
  E2  the SHA-256 stated in its README equals the same digest,
  E3  core-harness.lean has the registered digest,
  E4  core-check.txt is exactly the registered axiom line,
  E5  (--manifest) every entry of PACKAGE_DIR/MANIFEST.sha256 matches its file.
Prints a JSON report; exit 0 iff all run checks pass (ACCEPT), 1 otherwise (REJECT_PROVENANCE).
"""
import hashlib, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REG = json.load(open(os.path.join(HERE, "..", "sources", "registry.json"), encoding="utf-8"))


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def main():
    d = sys.argv[1]
    ev = REG["evidence_files"]
    out = {}
    out["E1_proof_digest"] = sha(os.path.join(d, "oeis-a026225.lean")) == ev["replacement/oeis-a026225.lean"]
    readme = open(os.path.join(d, "README.md"), encoding="utf-8").read()
    stated = re.findall(r"SHA-256 `([0-9a-f]{64})`", readme)
    out["E2_readme_states_digest"] = stated == [ev["replacement/oeis-a026225.lean"]]
    out["E3_harness_digest"] = sha(os.path.join(d, "core-harness.lean")) == ev["replacement/core-harness.lean"]
    out["E4_axiom_record"] = open(os.path.join(d, "core-check.txt"), encoding="utf-8").read() == REG["core_check_txt"]
    if "--manifest" in sys.argv:
        pkg = sys.argv[sys.argv.index("--manifest") + 1]
        ok = True
        for line in open(os.path.join(pkg, "MANIFEST.sha256"), encoding="utf-8"):
            digest, name = line.rstrip("\n").split("  ", 1)
            p = os.path.join(pkg, name)
            ok = ok and os.path.isfile(p) and sha(p) == digest
        out["E5_package_manifest"] = ok
    verdict = "ACCEPT" if all(out.values()) else "REJECT_PROVENANCE"
    print(json.dumps({"checks": out, "verdict": verdict}, indent=2))
    return 0 if verdict == "ACCEPT" else 1


if __name__ == "__main__":
    sys.exit(main())
