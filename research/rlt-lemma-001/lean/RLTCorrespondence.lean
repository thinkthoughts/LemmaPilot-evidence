notation "ℕ" => Nat
def Function.update (f : Nat → Nat) (k v i : Nat) := if i = k then v else f i
theorem Function.update_apply (f : Nat → Nat) (k v i : Nat) :
  Function.update f k v i = if i = k then v else f i := rfl
namespace OMA.S_oeis_a026225

/-- One step of the filling rule for `n`: write `n` at `R = n + n / 2` if `n` is odd or position
`L = n - n / 2` is already filled, otherwise write `n` at `L`. -/
def step (f : ℕ → ℕ) (n : ℕ) : ℕ → ℕ :=
  if n % 2 = 1 ∨ f (n - n / 2) ≠ 0 then Function.update f (n + n / 2) n
  else Function.update f (n - n / 2) n

/-- The partially filled sequence after `n = 2, ..., N` have been processed; `0` marks an empty
position. Initially only `a(1) = 1` is set. -/
def stage : ℕ → ℕ → ℕ
  | 0 => fun k => if k = 1 then 1 else 0
  | N + 1 => if N + 1 < 2 then stage N else step (stage N) (N + 1)

/-- A026177 (offset 1). -/
def a (k : ℕ) : ℕ := stage (2 * k) k

/-- `k` is a term of A026179: `a j < a k` for all `1 ≤ j < k`. -/
def IsRecord (k : ℕ) : Prop := 1 ≤ k ∧ ∀ j : ℕ, 1 ≤ j → j < k → a j < a k

/-- `m` is a term of A026225: a number of the form `3 ^ i * (3 * k + 1)`. -/
def InA026225 (m : ℕ) : Prop := ∃ i k : ℕ, m = 3 ^ i * (3 * k + 1)

end OMA.S_oeis_a026225

/-! ## RLT-LEMMA-001F: RLT component ↔ Lean correspondence (appended; definitions above are the harness's) -/
open OMA.S_oeis_a026225
namespace RLTLemma001F

-- G01  RLT: ∃h. 7 = 2 × h + 1 ∧ 7 + h = 10      Lean `step` at n = 7: odd, R = n + n / 2 = 10.
theorem G01_rlt_statement : ∃ h, 7 = 2 * h + 1 ∧ 7 + h = 10 := ⟨3, rfl, rfl⟩
theorem G01_step_arith : 7 % 2 = 1 ∧ 7 + 7 / 2 = 10 := by decide
theorem G01_value : a 10 = 7 := by decide

-- G02  RLT: ∃h. 8 = 2 × h ∧ h + 4 = 8 ∧ 8 + h = 12   `step` at n = 8: L = 4 already filled, so R = 12.
theorem G02_rlt_statement : ∃ h, 8 = 2 * h ∧ h + 4 = 8 ∧ 8 + h = 12 := ⟨4, rfl, rfl, rfl⟩
theorem G02_step_arith : 8 % 2 = 0 ∧ 8 - 8 / 2 = 4 ∧ 8 + 8 / 2 = 12 := by decide
theorem G02_values : stage 7 4 = 3 ∧ a 12 = 8 := by decide

-- G03  RLT: ∃h. 4 = 2 × h ∧ h + 2 = 4 ∧ 4 + h = 6    `step` at n = 4: L = 2 empty, so a(2) = 4.
theorem G03_rlt_statement : ∃ h, 4 = 2 * h ∧ h + 2 = 4 ∧ 4 + h = 6 := ⟨2, rfl, rfl, rfl⟩
theorem G03_step_arith : 4 % 2 = 0 ∧ 4 - 4 / 2 = 2 ∧ 4 + 4 / 2 = 6 := by decide
theorem G03_values : stage 3 2 = 0 ∧ a 2 = 4 := by decide

-- G04–G06  RLT witnesses give `InA026225` with i = 0, 1, 2 (3^1 written 3, 3^2 written 3 × 3).
theorem G04_member (h : ∃ k, 4 = 3 * k + 1) : InA026225 4 := by
  obtain ⟨k, hk⟩ := h; exact ⟨0, k, by rw [Nat.pow_zero, Nat.one_mul]; exact hk⟩
theorem G05_member (h : ∃ k, 12 = 3 * (3 * k + 1)) : InA026225 12 := by
  obtain ⟨k, hk⟩ := h; exact ⟨1, k, by rw [Nat.pow_one]; exact hk⟩
theorem G06_member (h : ∃ k, 9 = (3 * 3) * (3 * k + 1)) : InA026225 9 := by
  obtain ⟨k, hk⟩ := h; exact ⟨2, k, by rw [show (3 : ℕ) ^ 2 = 3 * 3 from rfl]; exact hk⟩

-- G07 + G08  RLT proves the two components; the step from them to ¬ InA026225 5 is done here, in Lean.
theorem G07_lean : ¬ ∃ k, 5 = 3 * k + 1 := by rintro ⟨k, h⟩; omega
theorem G08_lean : ¬ ∃ k, 5 = 3 * k := by rintro ⟨k, h⟩; omega
theorem not_member_5_from_components (h0 : ¬ ∃ k, 5 = 3 * k + 1) (h1 : ¬ ∃ k, 5 = 3 * k) :
    ¬ InA026225 5 := by
  rintro ⟨i, k, hk⟩
  cases i with
  | zero => exact h0 ⟨k, by rw [Nat.pow_zero, Nat.one_mul] at hk; exact hk⟩
  | succ i => exact h1 ⟨3 ^ i * (3 * k + 1), by rw [hk, Nat.pow_succ, Nat.mul_right_comm, Nat.mul_comm _ 3]⟩

-- G09  RLT: 3 × 9 = 2 × 13 + 1     the early-write upper bound of `early_invariant` holds with equality.
theorem G09_values : a 13 = 9 ∧ 3 * a 13 = 2 * 13 + 1 ∧ InA026225 13 := ⟨by decide, by decide, ⟨0, 4, rfl⟩⟩

-- G10  RLT: 3 × 3 = 2 × 4 + 1 ∧ ∃z. (z + 1) + 3 = 2 × 2     so 4 is not a record (a(4) = 3 < 4 = a(2)).
theorem G10_not_record_4 : ¬ IsRecord 4 := by
  intro h
  have h2 := h.2 2 (by decide) (by decide)
  rw [show a 2 = 4 by decide, show a 4 = 3 by decide] at h2
  omega

-- G11  not found by RLT (no induction in Robinson's Q); Lean proves the universal form.
theorem G11_lean : ∀ m : ℕ, (2 * m + 1) + m = 3 * m + 1 := by intro m; omega

end RLTLemma001F

#print axioms RLTLemma001F.not_member_5_from_components
#print axioms RLTLemma001F.G10_not_record_4
#print axioms RLTLemma001F.G02_values
