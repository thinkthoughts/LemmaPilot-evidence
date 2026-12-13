# RLT-LEMMA-001 — Replay

## One command

```sh
git clone -b rlt-lemma-001 https://github.com/thinkthoughts/LemmaPilot-evidence
cd LemmaPilot-evidence
research/rlt-lemma-001/scripts/replay_all.sh /tmp/rlt-lemma-001-replay            # ≈ 20 min, ≈ 12 GB
research/rlt-lemma-001/scripts/replay_all.sh /tmp/rlt-lemma-001-replay --measure  # + compression timings
research/rlt-lemma-001/scripts/replay_all.sh /tmp/rlt-lemma-001-replay --skip-mathlib  # core + RLT only, ≈ 3 min
```

Requirements: git, python3 (3.10+), curl, Rust via rustup (the RLT checkout pins 1.97.0), network access to GitHub, `releases.lean-lang.org` and the Mathlib cache. elan and Lean 4.33.1 are installed if missing. Results go to `WORK_DIR/replay-results.tsv`; the script exits non-zero if any step is FAIL.

## Outcome vocabulary

| Outcome | Meaning |
|---|---|
| **PASS** | the step ran and its acceptance criterion held |
| **FAIL** | the step ran and its criterion did not hold |
| **BLOCKED** | a prerequisite (toolchain, network, checkout, cache) could not be obtained; nothing is concluded |
| **NOT_RUN** | skipped by option |

Lean and RLT have their own words inside steps: a Lean or RLT REJECT says the derivation was refused and leaves the statement's truth undetermined; RLT's NOT_FOUND_WITHIN_BOUNDS says nothing about truth.

## Steps and acceptance criteria

| Step | Criterion |
|---|---|
| R01 evidence provenance | `scripts/provenance_check.py`: proof digest, README-stated digest, harness digest and axiom record equal `sources/registry.json` |
| R02 package manifest | `sha256sum -c MANIFEST.sha256` inside the package |
| R03 core harness | `lean core-harness.lean` output equals `core-check.txt` |
| R04 reference model | all 14 checks of `reference/kimberling.py 1000000` |
| R05 Lean evaluation | Lean's a(1..20) equals the reference model |
| R06 RLT↔Lean correspondence | `lean/RLTCorrespondence.lean` compiles, no `sorryAx` |
| R07 RLT kernel replay | `rlt/replay.sh`: 17 outcomes equal `rlt/expected.tsv`; certificates regenerate byte-identically; RLT kernel unchanged |
| R08–R10 upstream checker | `tools/check.sh@c7adc2f8` accepts original, replacement, current main |
| R11 harness → upstream | `lean/HarnessCorrespondence.lean` proves `type_of% @OMA.S_oeis_a026225.main` with standard axioms |
| R12 adversarial suite | observed outcomes equal the committed `adversarial/results.json` (which records H02's departure from the pre-registration) |
| R13 compression | upstream metric, character and line counts, proof-term sizes equal `compression/measurements.json` (timings recorded, not compared) |
| R14 upstream status | upstream main's `proofs/oeis-a026225.lean` still equals the registered PR #222642 digest; a change is reported as FAIL so the assessment is revisited |

## Individual pieces

```sh
P=research/rlt-lemma-001
python3 -I $P/reference/kimberling.py 1000000
python3 -I $P/scripts/provenance_check.py activity/oeis-a026225/replacement --manifest $P
$P/rlt/replay.sh RLT_CHECKOUT out.tsv                       # RLT at 6514e29a
$P/scripts/upstream_check.sh OMA_AT_c7adc2f8 FC_AT_9097e2f9 $P/sources/proofs/replacement-lemmapilot.lean v.json
python3 -I $P/adversarial/run.py FC OMA results.json
python3 -I $P/compression/measure.py FC $P/sources/proofs $P/sources/prooflen-c7adc2f8.py m.json 3
```

## Results

The clean replay of the committed package is recorded in `records/clean-replay.tsv` (fresh clone of the pushed branch, fresh clones of every dependency, new working directory). Summary in `ASSESSMENT.md` §1, row 001G.
