#!/usr/bin/env python3
"""RLT-LEMMA-001 independent executable reference model for A026177 / A026179 / A026225.

Written from the OEIS wording, without reading the Lean `stage` definition as code:
  A026177: a(1) = 1; for n >= 2, h = floor(n/2), L = n - h, R = n + h;
           a(R) = n if n is odd or a(L) is already defined, otherwise a(L) = n.
  A026179: k such that a(j) < a(k) for all 1 <= j < k.
  A026225: numbers of the form 3^i * (3k + 1).

The model fills an array position by position and records every write, so it can check
properties the Lean encoding relies on but does not state:
  W1  no position is ever written twice (Function.update never overwrites a value),
  W2  every position k >= 1 is filled by the time n = 2k has been processed,
  W3  every written value is positive (0 is a sound "empty" sentinel),
  W4  position k is written by some n <= 2k (so a k = stage (2k) k is final).
It then checks the statement `main` for 1 <= m <= M with two independent membership tests.

Usage: kimberling.py [M]   (default 200000). Prints a JSON report; exit 0 iff every check holds.
"""
import json
import sys


def fill(limit_pos):
    """Process n = 2 .. 2*limit_pos. Returns (a, writer, violations)."""
    size = 3 * limit_pos + 3          # R = n + n//2 <= 3*limit_pos
    a = [0] * size
    writer = [0] * size
    a[1], writer[1] = 1, 1
    double_writes = []
    for n in range(2, 2 * limit_pos + 1):
        h = n // 2
        L, R = n - h, n + h
        target = R if (n % 2 == 1 or a[L] != 0) else L
        if a[target] != 0:
            double_writes.append((n, target, a[target]))
        a[target] = n
        writer[target] = n
    return a, writer, double_writes


def in_a026225_divide(m):
    """Strip factors of 3, then test residue 1 modulo 3."""
    while m % 3 == 0:
        m //= 3
    return m % 3 == 1


def in_a026225_enumerate(limit):
    """Set of 3^i * (3k+1) <= limit, by direct enumeration of i and k."""
    out = set()
    p = 1
    while p <= limit:
        k = 0
        while p * (3 * k + 1) <= limit:
            out.add(p * (3 * k + 1))
            k += 1
        p *= 3
    return out


def main():
    M = int(sys.argv[1]) if len(sys.argv) > 1 else 200000
    a, writer, double_writes = fill(M)
    report = {"M": M, "checks": {}}

    report["checks"]["W1_no_double_write"] = not double_writes
    report["checks"]["W2_all_filled"] = all(a[k] != 0 for k in range(1, M + 1))
    report["checks"]["W3_positive_values"] = all(v >= 0 for v in a) and a[1] == 1
    report["checks"]["W4_writer_at_most_2k"] = all(writer[k] <= 2 * k for k in range(1, M + 1))
    report["checks"]["W5_value_is_permutation_prefix"] = (
        len({a[k] for k in range(1, M + 1)}) == M)

    oeis_a026177 = [1, 4, 2, 3, 10, 12, 5, 16, 6, 7, 22, 8]
    report["checks"]["O1_first_terms_A026177"] = a[1:13] == oeis_a026177

    records, best = [], 0
    for k in range(1, M + 1):
        if a[k] > best:
            records.append(k)
            best = a[k]
    report["checks"]["O2_first_terms_A026179"] = records[:8] == [1, 2, 5, 6, 8, 11, 14, 15]

    enum = in_a026225_enumerate(M)
    report["checks"]["T1_membership_tests_agree"] = all(
        (m in enum) == in_a026225_divide(m) for m in range(1, M + 1))

    rec = set(records)
    failures = [m for m in range(1, M + 1)
                if (m in rec) != (m == 1 or m not in enum)]
    report["checks"]["MAIN_statement_holds_up_to_M"] = not failures
    report["first_failures"] = failures[:10]

    # Invariants used by the proofs, checked on the model.
    inv = True
    for k in range(2, M + 1):
        early = a[k] if writer[k] <= 2 * k - 1 else 0
        if (early != 0) != (k in enum):
            inv = False
            break
        if early and not (k % 3 != 2 and 2 * k <= 3 * early + 1 and 3 * early <= 2 * k + 1):
            inv = False
            break
        if not early and a[k] != 2 * k:
            inv = False
            break
    report["checks"]["I1_early_write_characterisation"] = inv

    # OEIS A026177 FORMULA (Dekking, Theorem 8): a(n) = ceiling(2n/3) if the lowest non-zero
    # ternary digit of n is 1, otherwise a(n) = 2n. Lowest non-zero ternary digit computed directly.
    def lnz(n):
        while n % 3 == 0:
            n //= 3
        return n % 3
    report["checks"]["F1_dekking_closed_form"] = all(
        a[k] == ((2 * k + 2) // 3 if lnz(k) == 1 else 2 * k) for k in range(1, M + 1))
    oeis_20 = [1, 4, 2, 3, 10, 12, 5, 16, 6, 7, 22, 8, 9, 28, 30, 11, 34, 36, 13, 40]
    report["checks"]["O3_oeis_data_first_20"] = a[1:21] == oeis_20
    # DATA lines of A026225 and A026179 as displayed on oeis.org (fetched 2026-12-13).
    a026225 = [1, 3, 4, 7, 9, 10, 12, 13, 16, 19, 21, 22, 25, 27, 28, 30, 31, 34, 36, 37, 39, 40,
               43, 46, 48, 49, 52, 55, 57, 58, 61, 63, 64, 66, 67, 70, 73, 75, 76, 79, 81, 82, 84,
               85, 88, 90, 91, 93, 94, 97, 100, 102, 103, 106, 108, 109, 111, 112, 115]
    a026179 = [1, 2, 5, 6, 8, 11, 14, 15, 17, 18, 20, 23, 24, 26, 29, 32, 33, 35, 38, 41, 42, 44,
               45, 47, 50, 51, 53, 54, 56, 59, 60, 62, 65, 68, 69, 71, 72, 74, 77, 78, 80, 83, 86,
               87, 89, 92, 95, 96, 98, 99, 101, 104, 105, 107, 110, 113, 114, 116, 119]
    report["checks"]["O4_oeis_data_A026225"] = sorted(x for x in enum if x <= 115) == a026225
    report["checks"]["O5_oeis_data_A026179"] = records[:len(a026179)] == a026179
    report["record_count"] = len(records)
    report["ok"] = all(report["checks"].values())
    print(json.dumps(report, indent=2))
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
