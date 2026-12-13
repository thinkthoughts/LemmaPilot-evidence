
-- RLT-LEMMA-001 measurement tail, appended after a candidate proof file (not part of any proof).
-- For every declaration added by this module that has a value: count, total expression size
-- without sharing (tree nodes) and allocated Expr objects (DAG size); also OMA.solution alone.
-- Iterating env.constants.map₂ waits for kernel checking, so all values are final.
open Lean Elab Command in
elab "#rlt_measure" : command => do
  let env ← getEnv
  let mut decls : Nat := 0
  let mut tree : Nat := 0
  let mut dag : Nat := 0
  let mut solTree : Nat := 0
  let mut solDag : Nat := 0
  for (name, ci) in env.constants.map₂.toList do
    if let some v := ci.value? (allowOpaque := true) then
      decls := decls + 1
      let t := v.sizeWithoutSharing
      let d ← v.numObjs
      tree := tree + t
      dag := dag + d
      if name == `OMA.solution then
        solTree := t
        solDag := d
  logInfo m!"RLT_MEASURE decls={decls} term_tree={tree} term_dag={dag} solution_tree={solTree} solution_dag={solDag}"

#rlt_measure
