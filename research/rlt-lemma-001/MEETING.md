# RLT-LEMMA-001 — Meeting brief: Dan Hawkley (thinkthoughts / RLT FRO) and Ilakkuvaselvi Manoharan (LemmaPilot)

Prepared without any prior response from LemmaPilot; every point stands on the public evidence and the replay.

## Ten-minute version

1. **Your A026225 replacement checks out.** Core-only harness and Left to Solve's own `check.sh` both accept it; axioms are exactly propext, Classical.choice, Quot.sound. The 4,968 vs 6,242 measurement reproduces exactly.
2. **The local `Function.update` is now formally equal to Mathlib's.** We proved it in Lean, and transported the harness theorem to upstream `main`. That turns "equivalent local implementation" from a description into a theorem.
3. **Upstream moved on 7 December.** PR #222642 (`1-13rm0d`) replaced the upstream proof with a 2,439-character one, so the replacement now measures `not_shorter`. Your archive of 9 December still reads as pending against the older main.
4. **Shorter is not smaller.** Your proof cut elaborated term size by about 7% and kernel time by about 22%. The new upstream proof is half your length in source and about 47% larger after elaboration.
5. **RLT checked ten arithmetic components** of the argument (write positions, membership witnesses, 5 ∉ A026225 in two parts, the 2k+1 bound, the m = 4 record failure). It cannot state the theorem itself: Robinson's Q has no induction. That limit is part of what we want to discuss.

## Questions for Ilak

- Q1. Does LemmaPilot plan a candidate below 2,439, and would it optimise source length (the upstream rule) or checked-proof size?
- Q2. Can the agent prove "no double write" for the filling rule in Lean (our open item O3)? It would close the encoding assumption behind every proof of this problem.
- Q3. Would you run `REPLAY.md` on your side, and record ACCEPT / REJECT / BLOCKED / NOT_RUN per claim?
- Q4. Which parts of LemmaPilot (prompts, search policy, piece composition in `piecefit.py`) could be published so that the agent, as well as its evidence, becomes reproducible?
- Q5. Receipt #1102 and the PR #76813 record: can you share API-level links so a reviewer can confirm them?

## What we ask LemmaPilot to criticise

The six RLT weaknesses in `RECIPROCAL.md` (R-W1 to R-W6), the hand-made RLT↔Lean correspondence above all, and the measurement proxies in `COMPRESSION.md`.

## Most promising next stage

**A joint, two-system certificate for one small finite statement, with a formal bridge.** Concretely: take the bounded "no double write for n ≤ N" property (O3), have LemmaPilot produce a Lean proof of the general statement, have RLT check its finite instances under Robinson's Q, and write the correspondence as a Lean theorem about the RLT formula's meaning. That would be the first result here where each system checks something the other also checks, with the link between them proved rather than described. It is small enough to finish and stringent enough to show where each method breaks.

## Logistics

- Package: `research/rlt-lemma-001/` on branch `rlt-lemma-001` of `thinkthoughts/LemmaPilot-evidence`.
- Replay: about 20 minutes and 12 GB with Mathlib; about 3 minutes for the core and RLT parts (`--skip-mathlib`).
- No upstream issue, PR or announcement was made in connection with this assessment.
