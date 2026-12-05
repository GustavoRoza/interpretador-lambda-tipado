module Interpreter where

import Lexer
import Parser

subst :: Expr -> Id -> Expr -> Expr 
subst (Var y) x v 
  | x == y    = v 
  | otherwise = Var y
subst (App e1 e2) x v = App (subst e1 x v) (subst e2 x v) 
subst (Lam y t body) x v 
  | x == y = Lam y t body 
  | otherwise = Lam y t (subst body x v)
subst (Let y e1 e2) x v
  | x == y    = Let y (subst e1 x v) e2
  | otherwise = Let y (subst e1 x v) (subst e2 x v)
subst (Sum e1 e2) x v = Sum (subst e1 x v) (subst e2 x v)
subst (Mult e1 e2) x v = Mult (subst e1 x v) (subst e2 x v)
subst (Equal e1 e2) x v = Equal (subst e1 x v) (subst e2 x v)
subst (If e1 e2 e3) x v = If (subst e1 x v) (subst e2 x v) (subst e3 x v)
subst (Less e1 e2) x v = Less (subst e1 x v) (subst e2 x v)
subst (And e1 e2) x v = And (subst e1 x v) (subst e2 x v)
subst (Or e1 e2) x v = Or (subst e1 x v) (subst e2 x v)
subst (Not e) x v = Not (subst e x v)
subst (Tuple es) x v = Tuple (map (\e -> subst e x v) es)
subst (Proj e i) x v = Proj (subst e x v) i
subst e _ _ = e 

-- Grande passo; assume programa bem tipado (typecheck antes)
eval :: Expr -> Expr
eval (Num n) = Num n
eval (Boolean b) = Boolean b
eval (Lam x t body) = Lam x t body
eval (Sum e1 e2) =
    let (Num v1) = eval e1
        (Num v2) = eval e2
      in Num (v1 + v2)
eval (Mult e1 e2) =
    let (Num v1) = eval e1
        (Num v2) = eval e2
      in Num (v1 * v2)
eval (Equal e1 e2) =
    let (Num v1) = eval e1
        (Num v2) = eval e2
      in Boolean (v1 == v2)
eval (If e1 e2 e3) =
    let (Boolean cond) = eval e1
      in if cond then eval e2 else eval e3
eval (Less e1 e2) =
    let (Num v1) = eval e1
        (Num v2) = eval e2
      in Boolean (v1 < v2)
eval (And e1 e2) =
    let (Boolean v1) = eval e1
      in if v1 then eval e2 else Boolean False
eval (Or e1 e2) =
    let (Boolean v1) = eval e1
      in if v1 then Boolean True else eval e2
eval (Not e) =
    let (Boolean v) = eval e
      in Boolean (not v)
eval (App e1 e2) =
    let (Lam x _ body) = eval e1
      in eval (subst body x e2)
eval (Let x e1 e2) = eval (subst e2 x e1)
eval (Tuple es) = Tuple (map eval es)
eval (Proj e i) =
    let (Tuple vs) = eval e
      in vs !! (i - 1)

step :: Expr -> Expr 
step (Sum (Num n1) (Num n2)) = Num (n1 + n2)
step (Sum (Num n1) e2) = 
    let e2' = step e2 
     in Sum (Num n1) e2' 
step (Sum e1 e2) = 
    let e1' = step e1 
     in Sum e1' e2 
step (Mult (Num n1) (Num n2)) = Num (n1 * n2)
step (Mult (Num n1) e2) = 
    let e2' = step e2 
     in Mult (Num n1) e2' 
step (Mult e1 e2) = 
    let e1' = step e1 
     in Mult e1' e2 
step (Equal (Num n1) (Num n2)) = Boolean (n1 == n2)
step (Equal (Num n1) e2) =
    let e2' = step e2
     in Equal (Num n1) e2'
step (Equal e1 e2) =
    let e1' = step e1
     in Equal e1' e2
step (If (Boolean True) e2 _) = e2
step (If (Boolean False) _ e3) = e3
step (If e1 e2 e3) =
    let e1' = step e1
     in If e1' e2 e3
step (Less (Num n1) (Num n2)) = Boolean (n1 < n2)
step (Less (Num n1) e2) =
    let e2' = step e2
     in Less (Num n1) e2'
step (Less e1 e2) =
    let e1' = step e1
     in Less e1' e2
step (And (Boolean True) e2) = e2
step (And (Boolean False) _) = Boolean False
step (And e1 e2) =
    let e1' = step e1
     in And e1' e2
step (Or (Boolean True) _) = Boolean True
step (Or (Boolean False) e2) = e2
step (Or e1 e2) =
    let e1' = step e1
     in Or e1' e2
step (Not (Boolean b)) = Boolean (not b)
step (Not e) =
    let e' = step e
     in Not e'
step (App (Lam x t body) arg) = subst body x arg
step (App e1 e2) = App (step e1) e2
step (Let x e1 e2) = subst e2 x e1
step (Tuple es) = case span isValue es of
                    (vs, e:rest) -> Tuple (vs ++ step e : rest)
                    (_, [])      -> Tuple es
step (Proj (Tuple es) i) | all isValue es = es !! (i - 1)
step (Proj e i) = Proj (step e) i
step e = e 

isValue :: Expr -> Bool
isValue (Num _) = True
isValue (Boolean _) = True
isValue (Lam _ _ _) = True
isValue (Tuple es) = all isValue es
isValue _ = False

execute :: Expr -> [Expr]
execute e | step e == e = [e] 
          | otherwise   = e : execute (step e) 