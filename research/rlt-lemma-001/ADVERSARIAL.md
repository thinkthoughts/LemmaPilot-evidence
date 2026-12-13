# RLT-LEMMA-001E — Adversarial verification

Pre-registration: `adversarial/mutations.json`, committed as `4794ad03` before the first run (SHA-256 `33b9e716…87fd`). Runner: `adversarial/run.py`. Results: `adversarial/results.json`. Each mutation is applied to a fresh copy of its base file; nothing is edited in place.

Three independent checks, so that each mutation shows which layer catches it:

- **lean_core** — the mutated core-only harness under Lean 4.33.1; ACCEPT needs no error and only the three standard axioms.
- **correspondence** — the mutated harness pushed through `lean/make_correspondence.py` and compiled against Mathlib and the pinned upstream statement; ACCEPT means the harness theorem transports to upstream `main`.
- **upstream_checker** — Left to Solve's `tools/check.sh` (lint, statement guard, axiom audit) on a mutated replacement proof.
- **provenance** — `scripts/provenance_check.py` on mutated copies of the evidence files.

## Results: 25 of 26 pre-registered outcomes observed; 1 differs (kept)

| ID | Class | Mutation | lean_core | correspondence | Layer that decides |
|---|---|---|---|---|---|
| H00 | control | none | ACCEPT | ACCEPT | — |
| H01 | altered conclusion | ¬InA026225 → InA026225 | REJECT_COMPILE | REJECT_COMPILE | Lean |
| **H02** | changed quantifier domain | 1 ≤ m → 2 ≤ m | **REJECT_COMPILE** (predicted ACCEPT) | REJECT_COMPILE | Lean (see below) |
| H03 | indexing | a k := stage (2k−1) k | REJECT_COMPILE | REJECT_COMPILE | Lean |
| H04 | boundary | a(1) = 2 | REJECT_COMPILE | REJECT_COMPILE | Lean (statement still true ≤ 300) |
| H05 | sequence construction | parity test flipped | REJECT_COMPILE | REJECT_COMPILE | Lean |
| H06 | sequence construction | occupancy test flipped | REJECT_COMPILE | REJECT_COMPILE | Lean |
| H07 | incorrect `Function.update` | erases other positions | REJECT_COMPILE | REJECT_COMPILE | Lean |
| H08 | incorrect `Function.update` | write-once update | REJECT_COMPILE | REJECT_COMPILE | Lean (statement still true ≤ 300) |
| H09 | altered record predicate | `<` → `≤` | **ACCEPT** | REJECT_COMPILE | **correspondence only** |
| H10 | altered membership | 3k+1 → 3k+2 | REJECT_COMPILE | REJECT_COMPILE | Lean |
| H11 | unauthorized axiom | `axiom rlt_extra` | REJECT_AXIOMS | REJECT_AXIOMS | axiom audit |
| H12 | admitted proof | `sorry` | REJECT_AXIOMS | REJECT_AXIOMS | axiom audit |
| V01 | valid alternative | rename a lemma | ACCEPT | ACCEPT | — |
| V02 | valid alternative | (3k+1)·3^i | REJECT_COMPILE | REJECT_COMPILE | false rejection (predicted) |
| V03 | valid alternative | binder order in IsRecord | REJECT_COMPILE | REJECT_COMPILE | false rejection (predicted) |
| V04 | valid alternative | comment inserted | ACCEPT | ACCEPT | — |

| ID | Class | Mutation | upstream_checker | Stage that rejected |
|---|---|---|---|---|
| U00 | control | none | ACCEPT | — |
| U01 | changed quantifier domain | explicit type with 2 ≤ m | REJECT_GUARD | lint (`type_of%` form required) |
| U02 | unauthorized axiom | `axiom rlt_extra` | REJECT_GUARD | lint (`forbidden: 'axiom'`) |
| U03 | admitted proof | `sorry` | REJECT_GUARD | lint (`forbidden: 'sorry'`) |

| ID | Mutation | provenance |
|---|---|---|
| P00 | none | ACCEPT |
| P01 | one byte of the archived proof | REJECT_PROVENANCE (E1) |
| P02 | README's stated SHA-256 | REJECT_PROVENANCE (E2) |
| P03 | extra axiom in `core-check.txt` | REJECT_PROVENANCE (E4) |
| P04 | package file changed after `MANIFEST.sha256` | REJECT_PROVENANCE (E5) |

## Reading the results

- **Truth of each mutated proposition, computed separately** (`adversarial/mutant_truth.py`, m ≤ 300, `records/mutant-truth-300.json`): H01, H03, H06, H07 and H10 fail at m = 2, H05 at m = 4. H02, H04, H08 and H09 hold for every m ≤ 300 (evidence, not proof).
- **Lean rejects every mutation whose proposition is false** (H01, H03, H05, H06, H07, H10). A REJECT says the derivation was refused; the counterexamples above are what show these propositions false.
- **H04 is a true-but-rejected mutation.** Starting the sequence at a(1) = 2 leaves the record statement intact up to 300, but `stage_bound` (`stage N k ≤ max N 1`) fails, so the proof breaks. Like H08 below, this measures proof robustness.
- **H09 is the case Lean alone cannot catch.** With `a j ≤ a k` the harness still compiles, because `a` is injective and the proof's inequalities survive. The proposition is a different (here equivalent) one, and only the correspondence check, which demands equality with the upstream definition, rejects it. This is the concrete reason a core-only harness needs a correspondence check: the harness states its own definitions.
- **H02, the unexpected result.** The prediction was that Lean would accept the weaker domain `2 ≤ m`. The proof instead passes `hm : 2 ≤ m` to lemmas typed `1 ≤ m` (`late_value`, and the `m = 1` branch), and Lean refuses the mismatch. The weaker statement is true; this proof is simply not written to prove it. Recorded as observed.
- **H08 and V02/V03 are false rejections relative to mathematics.** The write-once update agrees with the real update on every reachable state (reference check W1), and V02/V03 are equivalent formulations, yet the proof is fragile to their syntax. These were predicted. They measure proof robustness, not soundness.
- **On the upstream side, lint stops all three attacks before the statement guard and axiom audit run.** The deeper layers were exercised by the core-side H11/H12 and by the guard's acceptance of U00; a mutation crafted to pass lint and reach the guard is listed as future work (Q5 in `ASSESSMENT.md`).
