#!/usr/bin/env python3
"""RLT-LEMMA-001F: generate the two non-membership component certificates (untrusted generator).

Usage: gen_nonmember.py RLT_CHECKOUT OUT_DIR

Loads the function definitions of RLT's own untrusted M3c generator (scripts/gen-m3c-tests.py at the
registered RLT commit) without running its module-level test generation, and writes:
  G08_not_dvd3_5.rlt   ¬(3 ∣ 5)                 (the M3c scheme, unchanged)
  G07_not_form_5.rlt   ¬(∃k. 5 = 3 × k + 1)     (one successor peel: 5 = S(3q) gives 4 = 3q by Q1,
                                                 so 3 ∣ 4, refuted by the M3c proof of ¬(3 ∣ 4))
Nothing here is trusted: `rlt check` replays every step in the unchanged kernel.
"""
import os
import sys

rlt_root, out = sys.argv[1], sys.argv[2]
src = open(os.path.join(rlt_root, "scripts", "gen-m3c-tests.py"), encoding="utf-8").read()
defs = src[src.index("def S(t, k):"): src.index("def sha(text):")]
ns = {"rlt": os.path.join(rlt_root, "target", "release", "rlt"), "subprocess": __import__("subprocess"),
      "re": __import__("re"), "os": os, "sys": sys, "hashlib": __import__("hashlib")}
exec(compile(defs, "gen-m3c-tests.py (function definitions)", "exec"), ns)

os.makedirs(out, exist_ok=True)
g08 = ns["not_dvd"]("LEMMA001.G08_not_dvd3_5", 3, 5)
open(os.path.join(out, "G08_not_dvd3_5.rlt"), "w", encoding="utf-8").write(
    "; RLT-LEMMA-001F G08: 3 does not divide 5 (M3c scheme via gen_nonmember.py)\n" + g08)

# ¬(3 ∣ 4) steps from the M3c scheme; their last step is labelled G.
inner = ns["not_dvd"]("X", 3, 4)
body = inner[inner.index("(steps") + len("(steps"):].rstrip()[:-2]
inner_steps = [l.strip() for l in body.strip().splitlines() if l.strip()]
inner_params = inner[inner.index("(params") + len("(params"):].split(")")[0].split()
q = "q0"
assert q not in inner_params
mine = [
    "(Wa (exists k (= 5 (+ (* 3 k) 1))) (hyp a))",
    f"(Wb (= 5 (+ (* 3 {q}) 1)) (hyp b))",
    f"(Wc1 (= (+ (* 3 {q}) 1) (S (+ (* 3 {q}) 0))) (inst add_succ (x (* 3 {q})) (y 0)))",
    f"(Wc2 (= (+ (* 3 {q}) 0) (* 3 {q})) (inst add_zero (x (* 3 {q}))))",
    f"(Wc3 (= (S (+ (* 3 {q}) 0)) (S (* 3 {q}))) (cong S Wc2))",
    f"(Wc4 (= (+ (* 3 {q}) 1) (S (* 3 {q}))) (trans Wc1 Wc3))",
    f"(Wc5 (= 5 (S (* 3 {q}))) (trans Wb Wc4))",
    f"(Wq1 (imp (= (S 4) (S (* 3 {q}))) (= 4 (* 3 {q}))) (inst q1_succ_inj (x 4) (y (* 3 {q}))))",
    f"(Wd (= 4 (* 3 {q})) (imp-elim Wq1 Wc5))",
    f"(We (exists k (= 4 (* 3 k))) (exists-intro {q} Wd))",
    "(Wf false (imp-elim G We))",
    f"(Wz false (exists-elim Wa {q} b Wf))",
    "(Wg (not (exists k (= 5 (+ (* 3 k) 1)))) (imp-intro a Wz))",
]
g07 = ns["proof"]("LEMMA001.G07_not_form_5", "¬(∃k. 5 = 3 × k + 1)", inner_steps + mine,
                  params=" ".join(inner_params + [q]))
open(os.path.join(out, "G07_not_form_5.rlt"), "w", encoding="utf-8").write(
    "; RLT-LEMMA-001F G07: 5 is not of the form 3k + 1 (gen_nonmember.py; ¬(3 ∣ 4) by the M3c scheme)\n" + g07)
print("wrote G07_not_form_5.rlt, G08_not_dvd3_5.rlt")
