module Lexer where 

import Data.Char (isAlpha, isAlphaNum, isDigit, isLower, isSpace)

type Id = String

data Token = TokNum Int 
           | TokSum
           | TokMult
           | TokOpenPar
           | TokClosePar
           | TokTrue
           | TokFalse
           | TokEq
           | TokIf
           | TokThen
           | TokElse
           | TokVar Id
           | TokLam
           | TokColon
           | TokArrow
           | TokTInt
           | TokTBool
           | TokAnd
           | TokOr
           | TokNot
           | TokLess
           | TokLet
           | TokIn
           | TokAssign
           | TokComma
           | TokProj Int
           deriving (Show, Eq)

data Expr = Num Int 
          | Boolean Bool
          | Sum Expr Expr 
          | Mult Expr Expr 
          | Equal Expr Expr 
          | If Expr Expr Expr 
          | Var Id 
          | Lam Id Ty Expr
          | App Expr Expr 
          | And Expr Expr
          | Or Expr Expr
          | Not Expr
          | Less Expr Expr
          | Let Id Expr Expr
          | Tuple [Expr]
          | Proj Expr Int
          deriving (Show, Eq)

data Ty = TInt 
        | TBool 
        | TFun Ty Ty
        | TTuple [Ty]
        deriving (Show, Eq)

lexer :: String -> [Token]
lexer [] = []
lexer ('+':cs) = TokSum : lexer cs 
lexer ('*':cs) = TokMult : lexer cs
lexer ('(':cs) = TokOpenPar : lexer cs
lexer (')':cs) = TokClosePar : lexer cs
lexer ('=':'=':cs) = TokEq : lexer cs
lexer ('=':cs) = TokAssign : lexer cs
lexer ('&':'&':cs) = TokAnd : lexer cs
lexer ('|':'|':cs) = TokOr : lexer cs
lexer ('<':cs) = TokLess : lexer cs
lexer ('-':'>':cs) = TokArrow : lexer cs
lexer ('\\':cs) = TokLam : lexer cs
lexer (':':cs) = TokColon : lexer cs
lexer (',':cs) = TokComma : lexer cs
lexer ('.':cs@(c:_)) | isDigit c = lexProj cs
lexer (c:cs) | isSpace c = lexer cs
             | isDigit c = lexNum (c:cs)
             | isAlpha c = lexWord (c:cs)
             | otherwise = error ("Erro lexico: caracter invalido '" ++ [c] ++ "'")

lexNum :: String -> [Token]
lexNum cs = case span isDigit cs of
              (numStr, rest) -> TokNum (read numStr) : lexer rest

lexProj :: String -> [Token]
lexProj cs = case span isDigit cs of
               (numStr, rest) -> TokProj (read numStr) : lexer rest

lexWord :: String -> [Token]
lexWord cs = case span isWordChar cs of
               ("true", rest)  -> TokTrue : lexer rest
               ("false", rest) -> TokFalse : lexer rest
               ("if", rest)    -> TokIf : lexer rest
               ("then", rest)  -> TokThen : lexer rest
               ("else", rest)  -> TokElse : lexer rest
               ("Int", rest)   -> TokTInt : lexer rest
               ("Bool", rest)  -> TokTBool : lexer rest
               ("not", rest)   -> TokNot : lexer rest
               ("let", rest)   -> TokLet : lexer rest
               ("in", rest)    -> TokIn : lexer rest
               (word@(c:_), rest)
                 | isLower c -> TokVar word : lexer rest
                 | otherwise -> error ("Erro lexico: nome invalido '" ++ word ++ "'")
  where isWordChar c = isAlphaNum c || c == '_'
