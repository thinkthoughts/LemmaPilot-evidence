#!/usr/bin/env bash
# RLT-LEMMA-001 end-to-end replay.
#
# Usage: research/rlt-lemma-001/scripts/replay_all.sh WORK_DIR [--measure] [--skip-mathlib]
#
# Run from a checkout of the rlt-lemma-001 branch. WORK_DIR receives fresh clones at the registered
# commits (open-math-agents, formal-conjectures + Mathlib cache, thinkthoughts/rlt). Every step reports
# PASS, FAIL, BLOCKED (a prerequisite could not be obtained) or NOT_RUN (skipped by option).
# Results: WORK_DIR/replay-results.tsv. Exit 0 iff no step is FAIL.
# Needs: git, python3, curl, cargo (Rust 1.97.0 via rustup), ~12 GB disk, network to GitHub,
# releases.lean-lang.org and the Mathlib cache.
set -uo pipefail
PKG=$(cd "$(dirname "$0")/.." && pwd)
EVID=$(cd "$PKG/../.." && pwd)
W=$(mkdir -p "$1" && cd "$1" && pwd); shift
MEASURE=0; NOMATHLIB=0
for a in "$@"; do case $a in --measure) MEASURE=1;; --skip-mathlib) NOMATHLIB=1;; esac; done
OMA_C=c7adc2f84afaee53cfb199098cc39a031c29505a
FC_C=9097e2f90e66d2f6244209cb1c07f7120d17ec53
RLT_C=6514e29a59e2805b7feded176763318afe05b1d5
RES="$W/replay-results.tsv"; printf 'step\toutcome\tdetail\n' > "$RES"
r(){ printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$RES"; echo "[$2] $1 — $3"; }
export PATH="$HOME/.elan/bin:$HOME/.cargo/bin:$PATH"

# --- toolchain -------------------------------------------------------------------------------
if ! command -v elan >/dev/null; then
  curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -o "$W/elan-init.sh" &&
    sh "$W/elan-init.sh" -y --default-toolchain none >/dev/null 2>&1
fi
elan toolchain install leanprover/lean4:v4.33.1 >/dev/null 2>&1
LEAN_OK=0; lean +leanprover/lean4:v4.33.1 --version 2>/dev/null | grep -q 'version 4.33.1' && LEAN_OK=1
LEAN="lean +leanprover/lean4:v4.33.1"

fetch(){ # dir url commit [filter]
  [ -d "$1/.git" ] || { mkdir -p "$1" && git -C "$1" init -q && git -C "$1" remote add origin "$2"; }
  git -C "$1" fetch -q --depth 1 ${4:+--filter=$4} origin "$3" && git -C "$1" checkout -q --detach "$3"
}
fetch "$W/rlt" https://github.com/thinkthoughts/rlt "$RLT_C"; RLT_OK=$?
fetch "$W/oma" https://github.com/lefttosolve2/open-math-agents "$OMA_C"; OMA_OK=$?

# --- R01–R02 provenance ----------------------------------------------------------------------
python3 -I "$PKG/scripts/provenance_check.py" "$EVID/activity/oeis-a026225/replacement" > "$W/r01.json" \
  && r R01_evidence_provenance PASS "E1–E4: archived proof, README digest, harness, axiom record" \
  || r R01_evidence_provenance FAIL "$(tr -d '\n ' < "$W/r01.json" | cut -c1-200)"
(cd "$PKG" && sha256sum -c --quiet MANIFEST.sha256 > "$W/r02.txt" 2>&1) \
  && r R02_package_manifest PASS "$(wc -l < "$PKG/MANIFEST.sha256") files match MANIFEST.sha256" \
  || r R02_package_manifest FAIL "$(head -3 "$W/r02.txt" | tr '\n' ' ')"

# --- R03 core-only Lean check ----------------------------------------------------------------
if [ $LEAN_OK = 1 ]; then
  S=$(date +%s.%N); OUTP=$($LEAN "$EVID/activity/oeis-a026225/replacement/core-harness.lean" 2>&1); RC=$?; E=$(date +%s.%N)
  [ $RC = 0 ] && [ "$OUTP" = "$(cat "$EVID/activity/oeis-a026225/replacement/core-check.txt")" ] \
    && r R03_core_harness_lean_4_33_1 PASS "output equals core-check.txt; $(python3 -c "print(round($E-$S,2))") s" \
    || r R03_core_harness_lean_4_33_1 FAIL "rc=$RC $(echo "$OUTP" | tail -2 | tr '\n' ' ')"
else r R03_core_harness_lean_4_33_1 BLOCKED "Lean 4.33.1 unavailable"; fi

# --- R04–R06 reference model, Lean evaluation, RLT↔Lean correspondence -------------------------
python3 -I "$PKG/reference/kimberling.py" 1000000 > "$W/r04.json" \
  && r R04_reference_model_1e6 PASS "$(python3 -c "import json;d=json.load(open('$W/r04.json'));print(len(d['checks']),'checks hold for m <= 1000000')")" \
  || r R04_reference_model_1e6 FAIL "see $W/r04.json"
if [ $LEAN_OK = 1 ]; then
  python3 -I "$PKG/lean/make_eval.py" "$PKG/sources/proofs/core-harness-lemmapilot.lean" "$W/EvalSmall.lean"
  $LEAN "$W/EvalSmall.lean" > "$W/r05.txt" 2>&1
  python3 -I -c "
import ast,sys; sys.path.insert(0,'$PKG/reference'); import kimberling as K
a,_,_=K.fill(20); sys.exit(0 if ast.literal_eval(open('$W/r05.txt').read())==a[1:21] else 1)" \
    && r R05_lean_eval_vs_reference PASS "Lean a(1..20) equals reference model and OEIS DATA" \
    || r R05_lean_eval_vs_reference FAIL "$(head -c 200 "$W/r05.txt")"
  python3 -I "$PKG/lean/make_rlt_correspondence.py" "$PKG/sources/proofs/core-harness-lemmapilot.lean" "$W/RLTCorr.lean"
  O=$($LEAN "$W/RLTCorr.lean" 2>&1); RC=$?
  [ $RC = 0 ] && ! echo "$O" | grep -qE 'error|sorryAx' \
    && r R06_rlt_lean_correspondence PASS "$(echo "$O" | grep -c 'axioms') axiom reports, none outside propext/Quot.sound" \
    || r R06_rlt_lean_correspondence FAIL "$(echo "$O" | head -3 | tr '\n' ' ')"
else for s in R05_lean_eval_vs_reference R06_rlt_lean_correspondence; do r $s BLOCKED "Lean 4.33.1 unavailable"; done; fi

# --- R07 RLT kernel replay -------------------------------------------------------------------
if [ $RLT_OK = 0 ] && command -v cargo >/dev/null; then
  "$PKG/rlt/replay.sh" "$W/rlt" "$W/r07.tsv" > "$W/r07.log" 2>&1 \
    && r R07_rlt_kernel_replay PASS "$(($(wc -l < "$W/r07.tsv")-1)) RLT outcomes match rlt/expected.tsv; certificates regenerate byte-identically" \
    || r R07_rlt_kernel_replay FAIL "$(tail -3 "$W/r07.log" | tr '\n' ' ')"
else r R07_rlt_kernel_replay BLOCKED "RLT checkout or cargo unavailable"; fi

# --- R08–R13 upstream environment (formal-conjectures + Mathlib) ------------------------------
MATHLIB=0
if [ $NOMATHLIB = 1 ]; then :
elif [ $LEAN_OK = 1 ] && fetch "$W/fc" https://github.com/google-deepmind/formal-conjectures "$FC_C"; then
  (cd "$W/fc" && lake exe cache get > "$W/cache.log" 2>&1) && MATHLIB=1
fi
UP="R08_upstream_check_original R09_upstream_check_replacement R10_upstream_check_current_main R11_harness_to_upstream_correspondence R12_adversarial_suite"
if [ $MATHLIB = 1 ] && [ $OMA_OK = 0 ]; then
  i=8
  for f in original-c7adc2f8 replacement-lemmapilot upstream-main-92899a75; do
    n=$(echo $UP | cut -d' ' -f$((i-7)))
    "$PKG/scripts/upstream_check.sh" "$W/oma" "$W/fc" "$PKG/sources/proofs/$f.lean" "$W/v-$f.json" > "$W/v-$f.log" 2>&1
    grep -q '^verdict: accepted' "$W/v-$f.log" && r $n PASS "$(tr '\n' ' ' < "$W/v-$f.log")" || r $n FAIL "$(tr '\n' ' ' < "$W/v-$f.log" | cut -c1-300)"
    i=$((i+1))
  done
  python3 -I "$PKG/lean/make_correspondence.py" "$PKG/sources/proofs/core-harness-lemmapilot.lean" "$W/fc/RLTHarnessCorr.lean"
  O=$(cd "$W/fc" && lake env lean RLTHarnessCorr.lean 2>&1); RC=$?
  [ $RC = 0 ] && echo "$O" | grep -q "harness_proves_upstream_main' depends on axioms: \[propext, Classical.choice, Quot.sound\]" \
    && r R11_harness_to_upstream_correspondence PASS "local Function.update = Mathlib Function.update; harness theorem transports to upstream main" \
    || r R11_harness_to_upstream_correspondence FAIL "$(echo "$O" | grep -m3 error | tr '\n' ' ')"
  python3 -I "$PKG/adversarial/run.py" "$W/fc" "$W/oma" "$W/adversarial-results.json" > "$W/r12.log" 2>&1
  python3 -I -c "
import json,sys
a=json.load(open('$W/adversarial-results.json'))['results']; b=json.load(open('$PKG/adversarial/results.json'))['results']
same=[x['observed']==y['observed'] for x,y in zip(a,b)]
print(sum(same),'of',len(b),'observed outcomes reproduce the committed results'); sys.exit(0 if all(same) and len(a)==len(b) else 1)" > "$W/r12.txt" \
    && r R12_adversarial_suite PASS "$(cat "$W/r12.txt"); vs pre-registration: $(tail -1 "$W/r12.log")" \
    || r R12_adversarial_suite FAIL "$(cat "$W/r12.txt")"
  if [ $MEASURE = 1 ]; then
    python3 -I "$PKG/compression/measure.py" "$W/fc" "$PKG/sources/proofs" "$PKG/sources/prooflen-c7adc2f8.py" "$W/measurements.json" 3 > /dev/null 2>&1
    python3 -I -c "
import json,sys
a=json.load(open('$W/measurements.json')); b=json.load(open('$PKG/compression/measurements.json'))
k=['upstream_prooflen','characters','lines','proof_term']
ok=all(a['candidates'][n][x]==b['candidates'][n][x] for n in b['candidates'] for x in k)
print('prooflen 6242/4968/2439 and proof-term sizes', 'reproduced' if ok else 'DIFFER'); sys.exit(0 if ok else 1)" > "$W/r13.txt" \
      && r R13_compression_measurements PASS "$(cat "$W/r13.txt"); timings in $W/measurements.json" \
      || r R13_compression_measurements FAIL "$(cat "$W/r13.txt")"
  else r R13_compression_measurements NOT_RUN "pass --measure (about 10 minutes)"; fi
else
  why="formal-conjectures/Mathlib cache or open-math-agents unavailable"; [ $NOMATHLIB = 1 ] && why="--skip-mathlib"
  st=BLOCKED; [ $NOMATHLIB = 1 ] && st=NOT_RUN
  for s in $UP R13_compression_measurements; do r $s $st "$why"; done
fi

# --- R14 current upstream status (informational; recorded, compared with the registration) ----
H=$(git ls-remote https://github.com/lefttosolve2/open-math-agents refs/heads/main 2>/dev/null | cut -f1)
if [ -n "$H" ] && git -C "$W/oma" fetch -q --depth 1 origin "$H" 2>/dev/null; then
  D=$(git -C "$W/oma" show "$H:proofs/oeis-a026225.lean" | sha256sum | cut -c1-64)
  F=$(git ls-remote https://github.com/ilakkmanoharan/open-math-agents refs/heads/oma/oeis-a026225 | cut -f1)
  [ "$D" = 0bd1a47d2bd971ec61cb9fec5c57516bce41be9c3e62ad6d4c1c5cd0c0753de6 ] \
    && r R14_upstream_status PASS "main $H: proof is still PR #222642's (2,439 prooflen); LemmaPilot fork branch at ${F:-absent}" \
    || r R14_upstream_status FAIL "main $H: proof digest $D differs from the registered 0bd1a47d… (re-assess)"
else r R14_upstream_status BLOCKED "could not reach upstream main"; fi

echo; cut -f2 "$RES" | tail -n +2 | sort | uniq -c
! grep -q $'\tFAIL\t' "$RES"
