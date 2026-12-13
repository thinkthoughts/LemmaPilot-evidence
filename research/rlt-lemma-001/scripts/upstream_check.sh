#!/usr/bin/env bash
# RLT-LEMMA-001: run the upstream Left to Solve checker (tools/check.sh at the registered commit)
# on one candidate proof for oeis-a026225, inside a scratch worktree of open-math-agents.
#
# Usage: upstream_check.sh OMA_WORKTREE FC_CHECKOUT CANDIDATE.lean OUT_VERDICT.json
#   OMA_WORKTREE  scratch checkout of lefttosolve2/open-math-agents at c7adc2f84afaee53cfb199098cc39a031c29505a
#   FC_CHECKOUT   google-deepmind/formal-conjectures at 9097e2f90e66d2f6244209cb1c07f7120d17ec53 with Mathlib cache
# The candidate is copied over proofs/oeis-a026225.lean in the scratch worktree and the file is restored afterwards.
# Prints: verdict, wall seconds, peak RSS (MB) of the measured lean process tree.
set -uo pipefail
WT=$1; FC=$2; CAND=$(readlink -f "$3"); OUT=$(readlink -f "$4")
want=c7adc2f84afaee53cfb199098cc39a031c29505a
[ "$(git -C "$WT" rev-parse HEAD)" = "$want" ] || { echo "worktree not at $want" >&2; exit 2; }
cd "$WT"
cp proofs/oeis-a026225.lean /tmp/oeis-a026225.lean.orig
cp "$CAND" proofs/oeis-a026225.lean
start=$(date +%s.%N)
OMA_FC="$FC" python3 -I - "$OUT" <<'EOF'
import resource, subprocess, sys, json
rc = subprocess.run(["tools/check.sh", "proofs/oeis-a026225.lean", sys.argv[1]]).returncode
r = resource.getrusage(resource.RUSAGE_CHILDREN)
print(json.dumps({"rc": rc, "peak_rss_mb": round(r.ru_maxrss / 1024, 1)}))
EOF
end=$(date +%s.%N)
cp /tmp/oeis-a026225.lean.orig proofs/oeis-a026225.lean
git -C "$WT" diff --quiet || { echo "worktree not restored" >&2; exit 2; }
python3 -I -c 'import json,sys;d=json.load(open(sys.argv[1]));print("verdict:",d["verdict"],"|",d["reason"])' "$OUT"
echo "wall_seconds: $(python3 -c "print(round($end-$start,2))")"
