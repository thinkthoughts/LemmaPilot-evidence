# RLT-LEMMA-001F — Independent RLT kernel artifacts

## What RLT is, as registered

`thinkthoughts/rlt` at `6514e29a`, used unchanged (the replay script refuses a checkout whose `kernel/`, `syntax/`, `cli/` or `spec/` differ from that commit, and checks a digest of the kernel sources). The kernel checks first-order derivations with 20 inference rules over terms in `0, S, +, ×`, under SHA-256-pinned axiom sets; here every artifact uses **ROBINSON-Q** (Q1–Q7). Robinson's Q has no induction schema, and numerals are unary up to 1000. Exponentiation, division, remainder and functions on ℕ (such as `stage`) are outside the language.

Consequently RLT can check **ground instances and finite case analyses** of the A026225 argument, and cannot state the universal theorem `main`. That boundary determined what was attempted.

## Artifacts (all kernel-replayed; `records/rlt-replay.tsv`)

| ID | RLT statement (as checked) | How produced | Verdict | Lean counterpart (`lean/RLTCorrespondence.lean`) |
|---|---|---|---|---|
| G01 | ∃h. 7 = 2 × h + 1 ∧ 7 + h = 10 | `rlt prove` | ACCEPT | `step` at n = 7: `7 % 2 = 1 ∧ 7 + 7/2 = 10`; `a 10 = 7` |
| G02 | ∃h. 8 = 2 × h ∧ h + 4 = 8 ∧ 8 + h = 12 | `rlt prove` | ACCEPT | `8 - 8/2 = 4`, `8 + 8/2 = 12`; `stage 7 4 = 3`, `a 12 = 8` |
| G03 | ∃h. 4 = 2 × h ∧ h + 2 = 4 ∧ 4 + h = 6 | `rlt prove` | ACCEPT | `stage 3 2 = 0`, `a 2 = 4` |
| G04 | ∃k. 4 = 3 × k + 1 | `rlt prove` | ACCEPT | ⇒ `InA026225 4` (i = 0) |
| G05 | ∃k. 12 = 3 × (3 × k + 1) | `rlt prove` | ACCEPT | ⇒ `InA026225 12` (i = 1) |
| G06 | ∃k. 9 = (3 × 3) × (3 × k + 1) | `rlt prove` | ACCEPT | ⇒ `InA026225 9` (i = 2) |
| G07 | ¬(∃k. 5 = 3 × k + 1) | `rlt/gen_nonmember.py` | ACCEPT | i = 0 case of `¬ InA026225 5` |
| G08 | ¬(3 ∣ 5), i.e. ¬(∃k. 5 = 3 × k) | `rlt/gen_nonmember.py` (RLT's M3c scheme) | ACCEPT | i ≥ 1 case of `¬ InA026225 5` |
| G09 | 3 × 9 = 2 × 13 + 1 | `rlt prove` | ACCEPT | `a 13 = 9`, `3 * a 13 = 2 * 13 + 1` (early bound with equality) |
| G10 | 3 × 3 = 2 × 4 + 1 ∧ ∃z. (z + 1) + 3 = 2 × 2 | `rlt prove` | ACCEPT | `¬ IsRecord 4` |
| G11 | ∀m. (2 × m + 1) + m = 3 × m + 1 | `rlt prove` | NOT_FOUND_WITHIN_BOUNDS | Lean: `omega` |

Every ACCEPT is unconditional (Γ = ∅) relative to ROBINSON-Q; G01–G06, G09, G10 use Q4–Q7, G07–G08 use all of Q1–Q7. Certificates are in `rlt/certificates/`, goals in `rlt/goals/`. The prover and the generator are outside RLT's trusted base: the replay re-generates every certificate (byte-identical), and `rlt check` replays each from its bytes.

## Negative controls (all as expected; `rlt/expected.tsv` written before the run)

| ID | Input | Result |
|---|---|---|
| N01 | ∃k. 5 = 3 × k + 1 (false) | NOT_FOUND_WITHIN_BOUNDS |
| N02 | ∃h. 7 = 2 × h + 1 ∧ 7 + h = 11 (false) | NOT_FOUND_WITHIN_BOUNDS |
| T01 | G01 certificate, goal edited to `7 + h = 11` | REJECT: last step proves the original goal |
| T02 | G09 certificate declaring PEANO-ADD | REJECT at step s1: `mul_succ` unregistered |
| T03 | G07 certificate with the Q1 step removed | REJECT at step Wd: premise not an earlier step |
| T04 | G08 certificate concluding ¬(3 ∣ 6) | REJECT at step G: discharged assumption mismatch |

NOT_FOUND is reported by RLT as saying nothing about truth; N01 and N02 are false and G11 is true, and all three end the same way.

## Precise scope of the RLT result

- **Checked by the RLT kernel:** ten ground arithmetic facts, each a concrete instance of a step in the Lean proof (write positions of the filling rule, membership witnesses for i = 0, 1, 2, the two components of 5 ∉ A026225, the early-write bound at k = 13, the record failure at m = 4).
- **Checked in Lean, bridging to the A026225 definitions:** each RLT statement re-proved, plus the Lean facts it corresponds to (`a 10 = 7`, `InA026225 12`, …), and one composition RLT cannot perform: `(¬∃k, 5 = 3k+1) → (¬∃k, 5 = 3k) → ¬ InA026225 5` (axioms: propext only).
- **Not checked by RLT:** `main`, `stage`, `a`, `IsRecord` and `InA026225` as definitions, and every universal step (all use induction).
- The correspondence between an RLT formula and a Lean expression is registered by statement text in the table above and by the Lean file; no tool translates one into the other.

## Prospective research (RLT side)

1. A registered induction schema (RLT-ROADMAP-001 already notes induction can enter as registered axioms) would make G11 and the universal residue lemmas statable.
2. A registered primitive-recursive definition mechanism for `stage` (a finite function table as a term) would let RLT check a(k) values themselves, not only the arithmetic around them.
3. A bounded "no double write up to N" certificate family would give RLT an independent check of the encoding assumption in CORRESPONDENCE.md, today covered only by computation.
