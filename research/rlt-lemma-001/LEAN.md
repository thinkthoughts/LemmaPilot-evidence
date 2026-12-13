# RLT-LEMMA-001B — Lean verification and axiom records

All runs: Lean 4.33.1 (commit `819816b2`), x86_64 Linux container, 2 cores. Source digests are in `sources/registry.json`.

## 1. Core-only harness (LemmaPilot's reported check)

| | |
|---|---|
| File | `activity/oeis-a026225/replacement/core-harness.lean`, SHA-256 `92fa53aa…25c8afc4` |
| Command | `lean core-harness.lean` |
| Output | `'OMA.solution' depends on axioms: [propext, Classical.choice, Quot.sound]` (`records/core-harness-lean-4.33.1.txt`) |
| Matches inherited `core-check.txt` | yes, byte for byte |
| Wall time / peak RSS | 2.43 s / 506 MB |
| Status | **PASS — newly observed** |

The harness body is the replacement proof verbatim: lines 30–194 equal replacement lines 6–170, and the theorem body equals replacement lines 172–206 (one trailing newline differs). Its definition block equals the upstream statement's block line for line, apart from doc comments and the `main … := sorry` declaration. Two local additions make it core-only: `notation "ℕ" => Nat` and a non-dependent `Function.update` with `Function.update_apply := rfl`.

## 2. Upstream environment (Left to Solve's own checker)

`scripts/upstream_check.sh` runs the unmodified `tools/check.sh` from open-math-agents `c7adc2f8` against formal-conjectures `9097e2f9` (the commit `data/catalog.json` pins), with Mathlib `0df444a3` from `lake exe cache get`. The checker lints, builds `OMAStatements.S_oeis_a026225`, compiles the proof with a statement guard (`example : type_of% @_root_.OMA.S_oeis_a026225.main := _root_.OMA.solution`), and audits axioms after a random nonce.

| Proof | Source | Verdict | Wall | Peak RSS |
|---|---|---|---|---|
| Original (Genbox, upstream at `c7adc2f8`) | SHA-256 `6b80ea49…` | accepted; axioms within propext, Classical.choice, Quot.sound | 32.2 s | 5.06 GB |
| LemmaPilot replacement | SHA-256 `9e230435…` | accepted; same axioms | 34.0 s | 5.05 GB |
| Current upstream main (PR #222642) | SHA-256 `0bd1a47d…` | accepted; same axioms | 32.7 s | 4.96 GB |

Verdict JSON files: `lean/verdicts/`. Status: **PASS — newly observed** for all three. Memory is dominated by importing Mathlib.

## 3. Axiom audit and admitted proofs

- All three proofs depend on exactly `propext`, `Classical.choice`, `Quot.sound` (Lean's standard classical axioms; the upstream rules accept exactly this set).
- Text search: the replacement contains `sorry`, `admit`, `axiom`, `native_decide`, `implemented_by`, `extern`, `unsafe`, `opaque`: zero occurrences. The axiom report is the authoritative check; the search is a cross-check.
- The replacement has one explicit classical step, `Classical.byContradiction` in `late_value`; library lemmas used by tactics may contribute `Classical.choice` as well (traced per theorem only for §4). The correspondence lemmas in §4 need only `propext` and `Quot.sound`.

## 4. Formal `Function.update` correspondence (001C, newly observed)

`lean/make_correspondence.py` mechanically renames the harness's local definitions (`Function.update` → `RLTH.update`, namespace → `RLTH.S`) and appends proofs, compiled against Mathlib and the upstream statement module (`lean/HarnessCorrespondence.lean`):

| Theorem | Statement | Axioms |
|---|---|---|
| `update_eq` | `@RLTH.update = @Function.update ℕ (fun _ => ℕ) _` | propext, Quot.sound |
| `stage_eq` | `∀ N, RLTH.S.stage N = OMA.S_oeis_a026225.stage N` | propext, Quot.sound |
| `harness_statement_iff_upstream` | harness proposition ↔ upstream proposition | propext, Quot.sound |
| `harness_proves_upstream_main` | `type_of% @OMA.S_oeis_a026225.main`, from `RLTH.solution` | propext, Classical.choice, Quot.sound |

So the local `Function.update` is Mathlib's `Function.update` at `ℕ → ℕ`, as an equation of functions — a proof for every input, rather than bounded testing. The harness check and the upstream check now establish the same proposition, by two routes.

## 5. Current upstream status (checked 2026-12-13)

| Item | Observation |
|---|---|
| Submission fork | `ilakkmanoharan/open-math-agents` branch `oma/oeis-a026225` is at `c628c7a3` (parent `c7adc2f8`); its `proofs/oeis-a026225.lean` is byte-identical to the archived proof (`9e230435…`). |
| LemmaPilot A026225 commit on upstream main | absent from the 52,078 upstream commits dated 2026-12-02 to 2026-12-13 (searched by author and by message). |
| Upstream proof replaced | Commit `1863af75` by `1-13rm0d` (2026-12-07 10:31 −05:00) "oeis-a026225", merged as PR #222642 (`92b21883`, 2026-12-07 22:14 UTC). |
| Upstream main now | `92899a75` (2026-12-13 16:35 UTC): proof SHA-256 `0bd1a47d…`, prooflen 2,439. |
| Consequence | Against current main the replacement measures `not_shorter 4968 2439`. Its 20.4% reduction is a correct measurement against `c7adc2f8`, the main of 2–3 December; the upstream shortest-proof slot has since moved to a proof 51% shorter than the replacement. |

Inherited, not reproduced here: receipt #1102 at lefttosolve.com, issue #185771, the HTTP 500/502/503 events, and Genbox's PR #76813 page (this session had git reads of the upstream repository and no GitHub API access).
