# RLT-LEMMA-001G — Reciprocal verification package

For Ilakkuvaselvi Manoharan (LemmaPilot) and any independent reviewer. The aim is two-directional: this package checks LemmaPilot's A026225 evidence, and it is built so that LemmaPilot (or anyone) can check RLT's methods and this assessment with equal force. Neither system is presumed stronger; the two prove different kinds of things.

## What each system established here

| | LemmaPilot (Lean 4 + Mathlib) | RLT (Robinson's Q kernel) |
|---|---|---|
| Statement proved | the full theorem `main` for all m | ten ground instances of steps of the proof |
| Proof found by | LemmaPilot's agent (process not published) | `rlt prove` bounded search, or a template generator |
| Checked by | Lean kernel, with Mathlib and the upstream checker | RLT's 20-rule kernel, axioms SHA-256-pinned |
| Axioms | propext, Classical.choice, Quot.sound + Lean's type theory | Q1–Q7 of Robinson's Q, first-order logic |
| Strength | universal, inductive, library-backed | small, separately auditable kernel; every axiom use listed per result |
| Limit seen here | proof fragile to equivalent reformulations (V02, V03, H04, H08) | no induction, no function definitions: `main` cannot be stated |

## How to challenge this assessment

Run `REPLAY.md`, then try to break the claims in this order (each line names the file to attack):

1. **Statement fidelity** — `CORRESPONDENCE.md` L1. Is `a k = stage (2k) k` really the final value? Is the overwriting `Function.update` faithful (open item O3)? Is `IsRecord 1` the right boundary?
2. **Correspondence proof** — `lean/make_correspondence.py`. Does the mechanical renaming preserve meaning? Could a mutated harness pass it? (H09 shows it catches a predicate change Lean misses.)
3. **Measurements** — `compression/measure.py`. Are tree size and object count the right proxies? Would `#count_heartbeats` or kernel-only replay (`lean4checker`) rank the proofs differently?
4. **Adversarial design** — `adversarial/mutations.json`. Add mutations; the runner takes any find/replace. Especially wanted: a mutation that passes Left to Solve's lint and reaches its statement guard (O5).
5. **RLT correspondence** — `RLT.md`, `lean/RLTCorrespondence.lean`. Each RLT formula is matched to a Lean expression by hand. Is any match wrong? Is any RLT statement weaker than claimed?
6. **Provenance** — `sources/registry.json`. Every commit and digest can be re-derived with `git` alone.

## How to challenge RLT itself

These are known weaknesses in RLT's methodology, offered as targets:

- **R-W1** Expressiveness: no induction and no recursive definitions; RLT checks arithmetic around a sequence, never the sequence. A Lean user will see this as a severe limit, correctly.
- **R-W2** Correspondence by hand: no tool maps an RLT formula to a Lean term; matches are asserted in text and backed by Lean re-proofs of the same statements.
- **R-W3** Unary numerals ≤ 1000: certificates grow with numeral size (G07 has 87 steps for numbers below 6; G09, about 3 × 9 = 2 × 13 + 1, has 273).
- **R-W4** Prover incompleteness: NOT_FOUND cannot separate true (G11) from false (N01) goals.
- **R-W5** Generator trust: G07/G08 come from a Python generator; the kernel replays them, but generator bugs could make RLT look weaker or stronger than it is in coverage terms.
- **R-W6** Independence: RLT and this assessment come from the same research effort (RLT FRO, AI-assisted). A reviewer outside that effort is the remedy.

## Acceptance protocol for a reviewer

For each claim in `ASSESSMENT.md` §1 record one of:

| Outcome | Use when |
|---|---|
| **ACCEPT** | you reproduced it and the stated criterion holds |
| **REJECT** | you reproduced the run and the criterion fails, or you found a counterexample to the claim |
| **BLOCKED** | you could not obtain a prerequisite |
| **NOT_RUN** | you chose not to check it |

A REJECT of any claim is a result of this collaboration, to be recorded alongside the original with the reviewer's evidence.

## What LemmaPilot could offer RLT in return

- A Lean statement for each RLT component (already drafted in `lean/RLTCorrespondence.lean`) that LemmaPilot's agent could try to shorten or generalise, testing whether RLT's ground instances are the natural ones.
- An attempt by LemmaPilot to prove O3 (no double write) in Lean, which would close the one encoding assumption left open here.
- Independent mutation proposals against RLT certificates (the T01–T04 pattern), checking that RLT's kernel refuses what it should.
