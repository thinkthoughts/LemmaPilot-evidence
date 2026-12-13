# RLT-LEMMA-001

Independent and reciprocal verification of LemmaPilot's A026225 evidence (`activity/oeis-a026225/replacement/`).

Start with [ASSESSMENT.md](ASSESSMENT.md). Then: [LEAN.md](LEAN.md) (verification and axiom records), [CORRESPONDENCE.md](CORRESPONDENCE.md), [COMPRESSION.md](COMPRESSION.md), [ADVERSARIAL.md](ADVERSARIAL.md), [RLT.md](RLT.md), [REPLAY.md](REPLAY.md), [RECIPROCAL.md](RECIPROCAL.md), [MEETING.md](MEETING.md).

| Folder | Contents |
|---|---|
| `sources/` | registry of commits, digests and toolchains; the four proof files and the upstream statement as measured; upstream `prooflen.py` |
| `lean/` | correspondence generators and their outputs; upstream-checker verdicts |
| `reference/` | independent executable reference model |
| `compression/` | measurement script, Lean measurement tail, results |
| `adversarial/` | pre-registered mutations, runner, results, mutant-truth evaluator |
| `rlt/` | RLT goals, certificates, generator, expected outcomes, replay script |
| `scripts/` | upstream checker wrapper, provenance check, end-to-end replay |
| `records/` | raw outputs of runs |

`MANIFEST.sha256` lists every file in this folder except itself.
