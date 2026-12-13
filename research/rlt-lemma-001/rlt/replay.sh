#!/usr/bin/env bash
# RLT-LEMMA-001F replay: RLT kernel replay of the A026225 component certificates.
# Usage: rlt/replay.sh RLT_CHECKOUT OUT.tsv
# RLT_CHECKOUT must be thinkthoughts/rlt at the registered commit, unmodified; the release binary is built here.
set -uo pipefail
R=$(readlink -f "$1"); OUT=$(readlink -f "$2"); D=$(cd "$(dirname "$0")" && pwd)
WANT=6514e29a59e2805b7feded176763318afe05b1d5
[ "$(git -C "$R" rev-parse HEAD)" = "$WANT" ] || { echo "RLT checkout not at $WANT" >&2; exit 2; }
git -C "$R" diff --quiet HEAD -- kernel syntax cli spec || { echo "RLT kernel/cli/spec modified" >&2; exit 2; }
KH=$(cd "$R" && find kernel -type f -name '*.rs' | sort | xargs sha256sum | sha256sum | cut -c1-64)
[ "$KH" = 4e502bd246592867d3c75905eda47b93f768d20373a23229a06dc2f8eff4389e ] || { echo "kernel digest $KH" >&2; exit 2; }
(cd "$R" && cargo build --release -q) || exit 2
RLT="$R/target/release/rlt"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
printf 'id\texpected\tobserved\tmatch\tdetail\n' > "$OUT"
rec(){ local m=no; [ "$2" = "$3" ] && m=yes; printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$m" "$4" >> "$OUT"; echo "$1 $3 ($m)"; }
chk(){ (cd "$R" && "$RLT" check "$1" > "$T/c.txt" 2>&1); local e=$?; case $e in 0) echo ACCEPT;; *) echo REFUSED;; esac; }
for id in G01_fill_n7 G02_fill_n8 G03_fill_n4 G04_member_4 G05_member_12 G06_member_9 G09_bound_13 G10_record_fail_4; do
  (cd "$R" && "$RLT" prove "$D/goals/$id.goal" --out "$T/$id.rlt" > /dev/null 2>&1)
  same=$(cmp -s "$T/$id.rlt" "$D/certificates/$id.rlt" && echo byte-identical || echo DIFFERS)
  o=$(chk "$D/certificates/$id.rlt"); rec "$id" ACCEPT "$o" "regenerated certificate $same; $(grep -m1 '^axioms used' "$T/c.txt" | tr -s ' ')"
done
python3 -I "$D/gen_nonmember.py" "$R" "$T/gen" > /dev/null
for id in G07_not_form_5 G08_not_dvd3_5; do
  same=$(cmp -s "$T/gen/$id.rlt" "$D/certificates/$id.rlt" && echo byte-identical || echo DIFFERS)
  o=$(chk "$D/certificates/$id.rlt"); rec "$id" ACCEPT "$o" "regenerated certificate $same; $(grep -m1 '^axioms used' "$T/c.txt" | tr -s ' ')"
done
for id in G11_odd_write_universal N01_false_member_5 N02_false_fill_n7; do
  (cd "$R" && "$RLT" prove "$D/goals/$id.goal" --out "$T/$id.rlt" > "$T/p.txt" 2>&1); e=$?
  o=$([ $e = 1 ] && echo NOT_FOUND || echo "EXIT_$e"); rec "$id" NOT_FOUND "$o" "$(grep -m1 '^bounds' "$T/p.txt" | tr -s ' ')"
done
sed 's/(goal "∃h. 7 = 2 × h + 1 ∧ 7 + h = 10")/(goal "∃h. 7 = 2 × h + 1 ∧ 7 + h = 11")/' "$D/certificates/G01_fill_n7.rlt" > "$T/T01.rlt"
sed 's/(axioms ROBINSON-Q)/(axioms PEANO-ADD)/' "$D/certificates/G09_bound_13.rlt" > "$T/T02.rlt"
grep -v '^    (Wq1 ' "$D/certificates/G07_not_form_5.rlt" > "$T/T03.rlt"
sed 's/(G (not (dvd 3 5))/(G (not (dvd 3 6))/' "$D/certificates/G08_not_dvd3_5.rlt" > "$T/T04.rlt"
for p in "T01_goal_altered T01" "T02_axioms_peano_add T02" "T03_step_deleted T03" "T04_conclusion_altered T04"; do
  set -- $p; cmp -s "$T/$2.rlt" "$D/certificates/$(case $2 in T01) echo G01_fill_n7;; T02) echo G09_bound_13;; T03) echo G07_not_form_5;; T04) echo G08_not_dvd3_5;; esac).rlt" && { rec "$1" REFUSED "TAMPER_NOT_APPLIED" ""; continue; }
  o=$(chk "$T/$2.rlt"); rec "$1" REFUSED "$o" "$(grep -m1 -E '^(verdict|error)' "$T/c.txt" | tr -s ' ' | cut -c1-160)"
done
git -C "$R" diff --quiet HEAD -- kernel syntax cli spec || { echo "RLT checkout modified during replay" >&2; exit 2; }
awk -F'\t' 'NR>1 && $4!="yes"{bad=1} END{exit bad}' "$OUT"
