#!/usr/bin/env python3
"""RLT-LEMMA-001 (001C): build lean/HarnessCorrespondence.lean from the archived core-only harness.

The harness is transformed mechanically (no definition is retyped):
  * its local `notation "ℕ"` line is dropped (Mathlib provides ℕ),
  * `Function.update` / `Function.update_apply` become `RLTH.update` / `RLTH.update_apply`,
  * namespace `OMA.S_oeis_a026225` becomes `RLTH.S`, theorem `OMA.solution` becomes `RLTH.solution`,
  * `#print axioms` is dropped.
Then fixed correspondence theorems are appended, proving that the harness definitions equal the
upstream Mathlib definitions and that the harness theorem transports to upstream `main`.

Usage: make_correspondence.py HARNESS.lean OUT.lean
"""
import sys

TAIL = r'''

/-! ## RLT-LEMMA-001 correspondence (appended; everything above is the transformed harness) -/

namespace RLTLemma001

open OMA.S_oeis_a026225 in
/-- The harness's local `update` is Mathlib's `Function.update` at `ℕ → ℕ`. -/
theorem update_eq : @RLTH.update = @Function.update ℕ (fun _ => ℕ) _ := by
  funext f k v i
  simp [RLTH.update, Function.update_apply]

theorem step_eq : RLTH.S.step = OMA.S_oeis_a026225.step := by
  funext f n
  simp only [RLTH.S.step, OMA.S_oeis_a026225.step, update_eq]

theorem stage_eq : ∀ N, RLTH.S.stage N = OMA.S_oeis_a026225.stage N
  | 0 => rfl
  | N + 1 => by
    simp only [RLTH.S.stage, OMA.S_oeis_a026225.stage, stage_eq N, step_eq]

theorem a_eq : RLTH.S.a = OMA.S_oeis_a026225.a := by
  funext k
  simp only [RLTH.S.a, OMA.S_oeis_a026225.a, stage_eq]

theorem isRecord_iff (k : ℕ) : RLTH.S.IsRecord k ↔ OMA.S_oeis_a026225.IsRecord k := by
  simp only [RLTH.S.IsRecord, OMA.S_oeis_a026225.IsRecord, a_eq]

theorem inA_eq : RLTH.S.InA026225 = OMA.S_oeis_a026225.InA026225 := rfl

/-- The harness's checked proposition, transported to the upstream Mathlib declaration's type. -/
theorem harness_proves_upstream_main : type_of% @OMA.S_oeis_a026225.main := by
  intro m hm
  rw [← isRecord_iff, ← inA_eq]
  exact RLTH.solution m hm

/-- The harness's own statement is the upstream statement read through the definitions above. -/
theorem harness_statement_iff_upstream :
    (∀ m : ℕ, 1 ≤ m → (RLTH.S.IsRecord m ↔ (m = 1 ∨ ¬ RLTH.S.InA026225 m))) ↔
    (∀ m : ℕ, 1 ≤ m → (OMA.S_oeis_a026225.IsRecord m ↔ (m = 1 ∨ ¬ OMA.S_oeis_a026225.InA026225 m))) := by
  simp only [isRecord_iff, inA_eq]

end RLTLemma001

#print axioms RLTLemma001.update_eq
#print axioms RLTLemma001.stage_eq
#print axioms RLTLemma001.harness_proves_upstream_main
#print axioms RLTLemma001.harness_statement_iff_upstream
'''


def transform(src):
    out = ["import OMAStatements.S_oeis_a026225", "import Mathlib", "",
           "-- Transformed from the archived core-only harness by lean/make_correspondence.py."]
    for line in src.splitlines():
        if line.startswith('notation "ℕ"') or line.startswith("#print axioms"):
            continue
        line = (line.replace("Function.update_apply", "RLTH.update_apply")
                    .replace("Function.update", "RLTH.update")
                    .replace("namespace OMA.S_oeis_a026225", "namespace RLTH.S")
                    .replace("end OMA.S_oeis_a026225", "end RLTH.S")
                    .replace("open OMA.S_oeis_a026225", "open RLTH.S")
                    .replace("theorem OMA.solution", "theorem RLTH.solution"))
        out.append(line)
    return "\n".join(out) + TAIL


if __name__ == "__main__":
    src = open(sys.argv[1], encoding="utf-8").read()
    open(sys.argv[2], "w", encoding="utf-8").write(transform(src))
