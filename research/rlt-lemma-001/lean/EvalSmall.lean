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

open OMA.S_oeis_a026225
#eval (List.range 20).map (fun k => a (k + 1))
