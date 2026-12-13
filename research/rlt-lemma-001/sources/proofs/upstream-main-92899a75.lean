import OMAStatements.S_oeis_a026225
import Mathlib

open OMA.S_oeis_a026225

theorem one (N k : ℕ) : stage (N + 1) k = stage N k ∨
    stage (N + 1) k = N + 1 ∧ 1 ≤ N ∧ (k = N + 1 + (N + 1) / 2 ∨ 2 * k = N + 1) := by
  simp only [stage]
  split
  · simp
  unfold step
  split <;> simp only [Function.update_apply] <;> split <;> omega

theorem W (N k : ℕ) : stage N k = 0 ∨ stage N k = 1 ∧ k = 1 ∨ 2 ≤ stage N k ∧ stage N k ≤ N ∧
    (k = stage N k + stage N k / 2 ∨ 2 * k = stage N k) := by
  induction N with
  | zero => simp only [stage]; split <;> omega
  | succ N ih => rcases one N k with h | ⟨h, h1, h2⟩ <;> rw [h] <;> omega

theorem stab (k a b : ℕ) (hab : a ≤ b)
    (h : ∀ N, a ≤ N → N < b → ¬(k = N + 1 + (N + 1) / 2 ∨ 2 * k = N + 1)) :
    stage b k = stage a k := by
  induction b, hab using Nat.le_induction with
  | base => rfl
  | succ b hab ih =>
    have := h b hab (by omega)
    rcases one b k with e | e
    · rw [e, ih fun N h1 h2 => h N h1 (by omega)]
    · omega

theorem ev (m k : ℕ) (h : 1 ≤ m) : stage (2 * m) k = if stage (2 * m - 1) m = 0 then
    (if k = m then 2 * m else stage (2 * m - 1) k) else (if k = 3 * m then 2 * m else stage (2 * m - 1) k) := by
  obtain ⟨t, rfl⟩ : ∃ t, m = t + 1 := ⟨m - 1, by omega⟩
  rw [show 2 * (t + 1) = 2 * t + 1 + 1 by ring, stage, show 2 * t + 1 + 1 - 1 = 2 * t + 1 by omega]
  simp only [step, show 2 * t + 1 + 1 - (2 * t + 1 + 1) / 2 = t + 1 by omega]
  split_ifs <;> (try simp only [Function.update_apply]) <;> (try split_ifs) <;> subst_vars <;> omega

theorem od (m : ℕ) (h : 1 ≤ m) : stage (2 * m + 1) (3 * m + 1) = 2 * m + 1 := by
  simp [stage, step, Function.update_apply, show ¬ 2 * m + 1 < 2 by omega,
    show (2 * m + 1) / 2 = m by omega, show (2 * m + 1) % 2 = 1 by omega]
  omega

theorem t3 (m : ℕ) : InA026225 (3 * m) ↔ InA026225 m := by
  constructor
  · rintro ⟨_ | i, k, h⟩
    · simp at h; omega
    · exact ⟨i, k, by rw [pow_succ] at h; linarith⟩
  · rintro ⟨i, k, h⟩
    exact ⟨i + 1, k, by rw [pow_succ]; linarith⟩

theorem n2 (k : ℕ) (hk : k % 3 = 2) : ¬ InA026225 k := by
  rintro ⟨_ | i, t, rfl⟩ <;> simp [pow_succ, Nat.mul_mod] at hk

theorem ei (k : ℕ) (hk : 1 ≤ k) : stage (2 * k - 1) k ≠ 0 ↔ InA026225 k := by
  induction k using Nat.strong_induction_on with
  | _ k ih =>
  obtain ⟨m, rfl | rfl | rfl⟩ : ∃ m, k = 3 * m ∨ k = 3 * m + 1 ∨ k = 3 * m + 2 := ⟨k / 3, by omega⟩
  · rw [t3, ← ih m (by omega) (by omega),
      stab (3 * m) (2 * m) (2 * (3 * m) - 1) (by omega) (by intros; omega), ev m _ (by omega)]
    have := W (2 * m - 1) (3 * m)
    split_ifs <;> omega
  · refine iff_of_true ?_ ⟨0, m, by simp⟩
    rcases m with _ | m
    · decide
    rw [stab _ (2 * (m + 1) + 1) _ (by omega) (by intros; omega), od _ (by omega)]
    omega
  · exact iff_of_false (by have := W (2 * (3 * m + 2) - 1) (3 * m + 2); omega) (n2 _ (by omega))

theorem OMA.solution : type_of% @OMA.S_oeis_a026225.main := by
  intro m hm
  have A (k) (hk : 1 ≤ k) : a k = if stage (2 * k - 1) k = 0 then 2 * k else stage (2 * k - 1) k := by
    rw [a, ev k k hk]; split_ifs <;> omega
  have := W (2 * m - 1) m
  constructor
  · rintro ⟨-, h⟩
    by_contra hc
    push Not at hc
    have e := (ei m hm).2 hc.2
    have := mt (n2 m) (not_not.2 hc.2)
    have h1 := h (m - 1 - m % 3) (by omega) (by omega)
    have := W (2 * (m - 1 - m % 3) - 1) (m - 1 - m % 3)
    rw [A _ (by omega), A m hm] at h1
    split_ifs at h1 <;> omega
  · intro h
    refine ⟨hm, fun j hj hjm => ?_⟩
    rcases h with rfl | h
    · omega
    rw [A j hj, A m hm, if_pos (not_not.1 (mt (ei m hm).1 h))]
    have := W (2 * j - 1) j
    split_ifs <;> omega
