# RLT-LEMMA-001C — Mathematical correspondence report

Five objects, four links. Each link names its method and whether it is a proof, a computation, or a reading.

```
(1) OEIS A026177 / A026179 / A026225  ──L1 reading + computation──  (2) upstream Lean statement
(2) upstream statement  ──L2 Lean statement guard (proof)──  (3) LemmaPilot replacement proof
(3) replacement  ──L3 textual identity──  (4) core-only harness  ──L4 Lean proof──  (2)
(5) independent Python reference model  ──L5 computation, m ≤ 10^6──  (1), (2), (4)
```

## L1 — OEIS ↔ upstream statement (reading, plus computation)

| OEIS wording | Upstream Lean (`statements/oeis-a026225.lean`) | Assessment |
|---|---|---|
| A026177: a(1) = 1 | `stage 0 = fun k => if k = 1 then 1 else 0` | matches; 0 is the "undefined" sentinel |
| for n ≥ 2: h = ⌊n/2⌋, L = n − h, R = n + h | `n / 2`, `n - n / 2`, `n + n / 2` (ℕ division and truncated subtraction) | matches; for n ≥ 2, n/2 ≤ n so truncation never applies |
| a(R) = n if n odd or a(L) defined, otherwise a(L) = n | `if n % 2 = 1 ∨ f (n - n / 2) ≠ 0 then update at R else update at L` | matches, given W3 (every written value is positive, so ≠ 0 is "defined") |
| processing order n = 2, 3, … | `stage (N+1) = if N+1 < 2 then stage N else step (stage N) (N+1)` | matches; `stage 1 = stage 0` |
| offset 1; a(k) is the final value | `a k = stage (2 * k) k` | correct: position k is written only by n with ⌈n/2⌉ = k (so n ∈ {2k−1, 2k}) or n + ⌊n/2⌋ = k (so n < k); hence by n ≤ 2k |
| A026179: k with A026177(j) < A026177(k) for all j < k | `IsRecord k := 1 ≤ k ∧ ∀ j, 1 ≤ j → j < k → a j < a k` | matches (indices from 1; k = 1 is vacuously a record) |
| A026225: numbers 3^i (3k+1) | `InA026225 m := ∃ i k, m = 3 ^ i * (3 * k + 1)` | matches the current OEIS name; i, k ≥ 0 |
| Old conjecture: A026179 = complement of A026225, except the initial 1 | `main : ∀ m ≥ 1, IsRecord m ↔ (m = 1 ∨ ¬ InA026225 m)` | matches; 1 ∈ A026225 (i = k = 0) and 1 ∈ A026179, hence the explicit `m = 1` |

**Exceptional case worth stating.** `Function.update` overwrites. The OEIS rule assigns each position once only if no position is targeted twice. The reference model confirms no double write for n ≤ 2·10^6 (check W1). Dekking's treatment of these sequences as permutations (arXiv:2001.08915, cited on the OEIS page) presupposes single writes; the paper itself was not checked here. The Lean statement encodes the sequence through overwriting updates; the upstream proof and the harness establish `main` for that encoding, and W1 is what makes the encoding equal OEIS's "already defined" reading. A Lean proof of "no double write" is not part of either proof; it is listed as an open item (O3 in `ASSESSMENT.md`).

Boundary and indexing checks against OEIS DATA (computed, `reference/kimberling.py`): A026177 first 20 terms; A026179 first 59 terms; A026225 terms ≤ 115; Dekking's closed form a(n) = ⌈2n/3⌉ when the lowest non-zero ternary digit of n is 1, else 2n (OEIS FORMULA), for all n ≤ 10^6. All hold.

## L2 — upstream statement ↔ replacement (proof)

The replacement declares `theorem OMA.solution : type_of% @OMA.S_oeis_a026225.main`; the upstream checker appends `example : type_of% @_root_.OMA.S_oeis_a026225.main := _root_.OMA.solution` and compiles it. Accepted (LEAN.md §2). This is a proof that the replacement proves the pinned upstream proposition, under Mathlib's elaboration.

## L3 — replacement ↔ harness (textual)

Harness lines 30–230 are replacement lines 6–206 (proof lemmas and the solution body). The harness theorem's type is written out as `∀ m : Nat, 1 ≤ m → (IsRecord m ↔ (m = 1 ∨ ¬ InA026225 m))`, the upstream `main` type, and its definitions are the upstream definitions with a local `Function.update`.

## L4 — harness ↔ upstream (Lean proof, newly established)

`lean/HarnessCorrespondence.lean` proves `@RLTH.update = @Function.update ℕ (fun _ => ℕ) _`, then equality of `step`, `stage`, `a`, `IsRecord`, `InA026225`, and derives `type_of% @OMA.S_oeis_a026225.main` from the harness theorem (LEAN.md §4). The "equivalent local implementation" claim in LemmaPilot's README is therefore established formally, for all inputs.

## L5 — independent executable reference model

`reference/kimberling.py` was written from the OEIS wording alone (array filling, explicit write log), with two independent A026225 membership tests (strip factors of 3; enumerate 3^i(3k+1)). Fourteen checks hold for m ≤ 10^6: no double write, every position filled by n = 2k, writer ≤ 2k, values form a permutation prefix, OEIS DATA for three sequences, Dekking's closed form, agreement of the membership tests, `main` itself, and the early-write characterisation the proofs rely on (`stage (2k−1) k ≠ 0 ↔ k ∈ A026225`, with 2k ≤ 3a(k)+1 ≤ 2k+2 when early, a(k) = 2k when late). Lean's own evaluation of the harness `a` gives a(1..20) = the model's values (`records/lean-eval-a1-20.txt`).

## Sequence construction, record positions, powers of three

The proof's structure, re-derived and checked: positions k ≡ 2 (mod 3) are never written early (`residue_two_empty`); k = 3m+1 is written early by n = 2m+1 (`early_one`, RLT G01-type arithmetic); k = 3m is written early iff m is (`early_multiple`, the self-similarity behind powers of three). Hence early ⇔ k ∈ A026225 (`early_iff`), early values satisfy 3a(k) ≤ 2k+1, late values are 2k, and a record fails at m ∈ A026225, m > 1, because some j ∈ {m−1, m−2} with j ≡ 2 (mod 3) has a(j) = 2j > a(m). The RLT components in `RLT.md` check concrete instances of each of these steps.
