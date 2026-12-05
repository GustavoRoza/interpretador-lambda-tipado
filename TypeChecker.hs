module TypeChecker where 

import Lexer

type Ctx = [(Id, Ty)]

lookupType :: Id -> Ctx -> Either String Ty 
lookupType x ctx = case lookup x ctx of 
  Just t -> Right t 
  Nothing -> Left $ "Variável não declarada " ++ x 

inferType :: Ctx -> Expr -> Either String Ty 
inferType _ (Num _) = Right TInt 
inferType _ (Boolean _) = Right TBool 
inferType ctx (Var x) = lookupType x ctx 
inferType ctx (Lam x tArg body) = do
  let ctx' = (x, tArg) : ctx 
  tBody <- inferType ctx' body 
  return (TFun tArg tBody)
inferType ctx (Let x e1 e2) = do
  t1 <- inferType ctx e1
  let ctx' = (x, t1) : ctx
  inferType ctx' e2
inferType ctx (App e1 e2) = do 
    tFun <- inferType ctx e1 
    tArg <- inferType ctx e2 
    case tFun of 
      (TFun tIn tOut) -> 
        if tIn == tArg 
          then Right tOut 
          else Left $ "Tipo de argumento incorreto. Esperado: " 
                      ++ show tIn ++ " Recebido: " ++ show tArg 
      _ -> Left "Erro: Tentativa de aplicar algo que não é função."  
inferType ctx (Sum e1 e2) = do 
    t1 <- inferType ctx e1 
    t2 <- inferType ctx e2 
    if t1 == TInt && t2 == TInt 
      then Right TInt 
      else Left "Erro: Soma exige dois inteiros"
inferType ctx (Mult e1 e2) = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == TInt && t2 == TInt
      then Right TInt
      else Left "Erro: Multiplicação exige dois inteiros"
inferType ctx (Equal e1 e2) = do 
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2 
    if t1 == TInt && t2 == TInt 
      then Right TBool 
      else Left "Erro: Comparação exige dois inteiros"
inferType ctx (If e1 e2 e3) = do 
    tCond <- inferType ctx e1 
    tThen <- inferType ctx e2 
    tElse <- inferType ctx e3 
    if tCond /= TBool 
      then Left "Erro: a condição do 'if' deve ser Booleana"
      else if tThen /= tElse 
             then Left "Erro: Ramos do 'if' devem ter o mesmo tipo"
             else Right tThen 
inferType ctx (Less e1 e2) = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == TInt && t2 == TInt
      then Right TBool
      else Left "Erro: Menor que exige dois inteiros"
inferType ctx (And e1 e2) = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == TBool && t2 == TBool
      then Right TBool
      else Left "Erro: E lógico exige dois booleanos"
inferType ctx (Or e1 e2) = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == TBool && t2 == TBool
      then Right TBool
      else Left "Erro: OU lógico exige dois booleanos"
inferType ctx (Not e) = do
    t <- inferType ctx e
    if t == TBool
      then Right TBool
      else Left "Erro: Negação exige um booleano"
inferType ctx (Tuple es) = do
    ts <- mapM (inferType ctx) es
    return (TTuple ts)
inferType ctx (Proj e i) = do
    t <- inferType ctx e
    case t of
      (TTuple ts) ->
        if i >= 1 && i <= length ts
          then Right (ts !! (i - 1))
          else Left $ "Erro: Índice " ++ show i ++ " fora da tupla de "
                      ++ show (length ts) ++ " elementos"
      _ -> Left "Erro: Projeção exige uma tupla"

typecheck :: Expr -> Expr 
typecheck e = case inferType [] e of 
                Right _  -> e 
                Left err -> error ("Type error: " ++ err)
