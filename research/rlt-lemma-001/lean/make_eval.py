#!/usr/bin/env python3
"""RLT-LEMMA-001: build lean/EvalSmall.lean = the harness definition block (copied mechanically, up to
`end OMA.S_oeis_a026225`) followed by #eval of a(1..20) for comparison with the Python reference model.
`stage` is evaluated without memoisation (2 calls per level), so only small k are feasible.
Usage: make_eval.py HARNESS.lean OUT.lean"""
import sys
src = open(sys.argv[1], encoding="utf-8").read()
head = src[: src.index("end OMA.S_oeis_a026225") + len("end OMA.S_oeis_a026225")]
tail = "\nopen OMA.S_oeis_a026225\n#eval (List.range 20).map (fun k => a (k + 1))\n"
open(sys.argv[2], "w", encoding="utf-8").write(head + "\n" + tail)
