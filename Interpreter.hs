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
subst (Sum e1 e2) x v = Sum (subst e1 x v) (subst e2 x v)
subst (Mult e1 e2) x v = Mult (subst e1 x v) (subst e2 x v)
subst (Equal e1 e2) x v = Equal (subst e1 x v) (subst e2 x v)
subst (If e1 e2 e3) x v = If (subst e1 x v) (subst e2 x v) (subst e3 x v)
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
eval (App e1 e2) =
    let (Lam x _ body) = eval e1
      in eval (subst body x e2)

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
step (App (Lam x t body) arg) = subst body x arg
step (App e1 e2) = App (step e1) e2
step e = e 

execute :: Expr -> [Expr]
execute e | step e == e = [e] 
          | otherwise   = e : execute (step e) 