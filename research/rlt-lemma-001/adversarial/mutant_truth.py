#!/usr/bin/env python3
"""RLT-LEMMA-001E: evaluate each harness mutation's proposition by computation for 1 <= m <= M.

Implements the Lean encoding (overwriting update, 0 = empty, a k = stage(2k) k) with the mutation applied,
and reports the first counterexample to the mutated `main`, or none up to M. A counterexample shows the
mutated proposition is false; "none up to M" is evidence only. Usage: mutant_truth.py [M]"""
import json, sys

def run(M, parity=1, occ_ne=True, a1=1, upd="std"):
    size = 3 * M + 3
    f = [0] * size; f[1] = a1
    for n in range(2, 2 * M + 1):
        h = n // 2; L, R = n - h, n + h
        filled = f[L] != 0
        cond = (n % 2 == parity) or (filled if occ_ne else not filled)
        t = R if cond else L
        if upd == "std": f[t] = n
        elif upd == "erase": g = [0] * size; g[t] = n; f = g
        elif upd == "once":
            if f[t] == 0: f[t] = n
    return f

def mutant(M, **kw):
    # a(k) = stage(2k - aidx) k: recompute with snapshots when aidx = 1
    aidx = kw.pop("aidx", 0); rec = kw.pop("rec", "lt"); form = kw.pop("form", 1)
    conc_neg = kw.pop("conc_neg", True); lo = kw.pop("lo", 1)
    if aidx:
        # stage(2k-1) k: value at k before n = 2k is processed
        size = 3 * M + 3; f = [0] * size; f[1] = kw.get("a1", 1); a = [0] * (M + 1)
        for n in range(2, 2 * M + 1):
            if n % 2 == 0 and n // 2 <= M: a[n // 2] = f[n // 2]
            h = n // 2; L, R = n - h, n + h
            t = R if (n % 2 == 1 or f[L] != 0) else L
            f[t] = n
    else:
        f = run(M, **kw); a = f[: M + 1]
    def member(m):
        p = 1
        while p <= m:
            if m % p == 0 and (m // p) % 3 == form: return True
            p *= 3
        return False
    best = None
    for m in range(1, M + 1):
        if rec == "lt": isrec = all(a[j] < a[m] for j in range(1, m))
        else: isrec = all(a[j] <= a[m] for j in range(1, m))
        rhs = (m == 1) or ((not member(m)) if conc_neg else member(m))
        if m >= lo and isrec != rhs: return m
    return None

M = int(sys.argv[1]) if len(sys.argv) > 1 else 300
cases = {"H00": {}, "H01": {"conc_neg": False}, "H02": {"lo": 2}, "H03": {"aidx": 1}, "H04": {"a1": 2},
         "H05": {"parity": 0}, "H06": {"occ_ne": False}, "H07": {"upd": "erase"}, "H08": {"upd": "once"},
         "H09": {"rec": "le"}, "H10": {"form": 2}}
out = {k: mutant(M, **v) for k, v in cases.items()}
print(json.dumps({"M": M, "first_counterexample": out}, indent=2))
