# RLT-LEMMA-001 — Independent and reciprocal verification of LemmaPilot's A026225 evidence

**Subject.** `activity/oeis-a026225/replacement/` in LemmaPilot-evidence (Ilakkuvaselvi Manoharan), a shorter Lean 4 proof of the Left to Solve problem `oeis-a026225`: apart from 1, the record positions of Kimberling's left-right filling permutation A026177 (A026179) are exactly the positive integers outside A026225 = {3^i(3k+1)}. The mathematical result is Dekking's; the accepted upstream proof is Genbox's; LemmaPilot's contribution is a shorter proof with a single early-write invariant.

**Assessment date.** 2026-12-13. **Branch.** `rlt-lemma-001` of `thinkthoughts/LemmaPilot-evidence`, created from the registered upstream `ilakkmanoharan/LemmaPilot-evidence@a4b6be7d`. Upstream files are preserved unchanged; everything added lives in `research/rlt-lemma-001/`.

## 1. Outcome by work package

| Package | Outcome | Basis |
|---|---|---|
| 001A Registration | **PASS** | `sources/registry.json`: 7 repositories at exact commits, 8 evidence digests, toolchains, Mathlib dependency pins |
| 001B Core-only reproduction | **PASS** (new) | Lean 4.33.1 output equals `core-check.txt` byte for byte; 2.4 s, 506 MB |
| 001B Upstream environment | **PASS** (new) | unmodified `tools/check.sh`: original, replacement and current main all accepted |
| 001B Axiom audit | **PASS** (new) | exactly propext, Classical.choice, Quot.sound; no admitted proofs |
| 001B Upstream status | **finding** | upstream proof replaced 2026-12-07 by a 2,439-character proof; LemmaPilot submission absent from upstream main |
| 001C `Function.update` correspondence | **PASS** (new, formal) | Lean proof: local update = Mathlib `Function.update`; harness theorem transports to upstream `main` |
| 001C OEIS ↔ statement ↔ model | **PASS** | reading table plus 14 computational checks to 10^6, OEIS DATA for three sequences, Dekking's closed form |
| 001D 20.4% reduction | **PASS** (reproduced) | `prooflen`: 4,968 vs 6,242; also −7% elaborated term size, lower kernel time |
| 001E Adversarial suite | **PASS**, 25/26 as pre-registered; H02 differs and is kept | pre-registration committed first (`4794ad03`) |
| 001F RLT kernel | **PASS** for components | 10 component certificates accepted by the unchanged kernel; 7 negative controls as expected; `main` itself is outside RLT's language |
| 001G Package and clean replay | **PASS**: 14 of 14 replay steps | fresh clone of `bfd18784` and of every dependency (REPLAY.md §Results; same machine) |

## 2. Principal findings

1. **The replacement proof is correct, and the claim about it is reproducible.** Both the core-only harness and Left to Solve's own checker accept it, with the standard axioms only.
2. **The "equivalent local `Function.update`" is now proved equivalent**, as an equation of functions, together with `stage`, `a`, `IsRecord`, `InA026225` and the full proposition (CORRESPONDENCE.md L4). The harness result and the upstream result are the same theorem.
3. **The 20.4% figure is a correct measurement against upstream main of 2–3 December.** The replacement is also about 7% smaller after elaboration and faster to check.
4. **The upstream situation has moved.** On 2026-12-07 PR #222642 (`1-13rm0d`) replaced the upstream proof with one of 2,439 characters by the same metric, 51% shorter than the replacement. The replacement now measures `not_shorter`. LemmaPilot's archive (committed 2026-12-09) describes the upstream as pending and does not mention this change. The submission fork branch still holds the archived proof.
5. **Shorter source and smaller checked proof can diverge.** The current upstream proof is the shortest in source and the largest after elaboration (+47% term size against the replacement). The upstream shortest-proof rule rewards the first measure only (COMPRESSION.md).
6. **A core-only harness needs a correspondence check.** Mutation H09 (`<` → `≤` in `IsRecord`) compiles in the harness and is caught only by the correspondence proof (ADVERSARIAL.md).
7. **RLT can check the arithmetic skeleton, and only that.** Robinson's Q has no induction and RLT has no function definitions, so `main` is out of reach; ten ground instances of the proof's steps are kernel-checked, and one composition (5 ∉ A026225 from two RLT components) is done in Lean (RLT.md).

## 3. Newly observed versus inherited

| Claim in LemmaPilot's README | Status here |
|---|---|
| Upstream size tool: 4,968 vs 6,242 (20.4%) | **reproduced** with `tools/prooflen.py@c7adc2f8` |
| Upstream linter accepted the candidate | **reproduced** (lint is the first stage of `check.sh`) |
| Core-only harness uses an equivalent local `Function.update` | **proved** (formal correspondence) |
| Lean 4.33.1 checked the full proposition; axioms propext, Classical.choice, Quot.sound | **reproduced** |
| "Upstream Mathlib CI is the final verification" / pending | **reproduced locally with the upstream checker**; upstream CI itself has no PR to run on |
| Archived proof SHA-256 `9e230435…`; fork commit `c628c7a3` on `c7adc2f8` | **confirmed** by git |
| Submission failures (HTTP 500/502/503), receipt #1102, issue #185771 | **inherited**, not reproduced (no GitHub API access in this session; lefttosolve.com not fetched) |
| Genbox's PR #76813 accepted | **inherited**; the original proof file is confirmed at upstream `9f415ee8` and `c7adc2f8` |

## 4. Trusted computing base, per method

| Method | Trusted |
|---|---|
| Core-only harness | Lean 4.33.1 kernel and elaborator; the harness's own definitions (closed by the correspondence proof) |
| Upstream checker | Lean kernel; Mathlib `0df444a3`; formal-conjectures `9097e2f9`; `tools/check.sh`, `lint.py`, `oma_stage.lean` at `c7adc2f8`; the statement file |
| Correspondence proof | the above, plus the mechanical renaming in `lean/make_correspondence.py` (inspectable, 85 lines including the appended proofs) |
| Reference model | CPython 3.13; `reference/kimberling.py`; my reading of the OEIS wording |
| RLT artifacts | RLT kernel at `6514e29a` (zero-dependency Rust), the pinned ROBINSON-Q file, the definitions file, Rust 1.97.0; the prover and generators are outside the TCB |
| Provenance | SHA-256 and git object identity; `sources/registry.json` |

## 5. Evidence repository versus agent implementation

The repository holds proofs, Lean harnesses, verification records, 39 source-revision patches (from an unpublished source repository, identified by original commit), media, and two utilities: `pilot.py` (bounded proof trials and Left to Solve catalog integration) and `piecefit.py` (composition of typed proof pieces with recorded Lean outcomes). The agent itself, meaning model prompts, search policy and the process that produced the replacement, is not in the registered repositories. This assessment therefore evaluates the evidence and the proof; it makes no claim about how the agent works or how often it succeeds. No revision patch touches `activity/oeis-a026225`; that folder entered the repository in `a4b6be7d` (2026-12-09).

## 6. Unresolved findings and open questions

- **O1.** Whether LemmaPilot intends to update the archive for the 2026-12-07 upstream change, and whether a new candidate below 2,439 is planned.
- **O2.** Receipt #1102, issue #185771 and the PR #76813 record are inherited; a reviewer with GitHub API access can confirm them.
- **O3.** "No double write" (each position written once) is confirmed computationally to 2·10^6 and is the assumption that equates the overwriting `Function.update` encoding with OEIS's "already defined" reading; it is not proved in Lean.
- **O4.** H02: the replacement proof does not generalise to the weaker domain `2 ≤ m`; harmless for the theorem, recorded as a robustness observation.
- **O5.** All three upstream mutations were stopped by lint before the statement guard or axiom audit ran; a mutation that passes lint and reaches the guard would test the deeper stages directly.
- **O6.** RLT reaches components only (RLT.md, prospective research items 1–3).

## 7. Attribution and disclosure

Mathematics: F. M. Dekking (arXiv:2001.08915); OEIS entries A026177, A026179, A026225 (C. Kimberling, P. Munn and others). Upstream statement: `@YevhenDiachenko0` (formal-conjectures / Left to Solve). Original proof: Genbox (PR #76813). Replacement: LemmaPilot, Ilakkuvaselvi Manoharan. Current upstream proof: `1-13rm0d` (PR #222642). RLT: thinkthoughts/rlt (RLT FRO); attribution follows rlt-fro.now/attribution/, keeping mathematical identities, source correspondence, numerical evidence and kernel-checked results distinct as above.

AI assistance: this assessment, its scripts and its Lean and RLT artifacts were produced by Claude (Anthropic) working for Dan Hawkley (thinkthoughts), who directed the research. Every result reported as PASS was produced by running the named tool; nothing is reported from model judgement alone.
