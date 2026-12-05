{
module Parser where
import Lexer
}

%name parser
%tokentype { Token }
%error { parseError }

%token
    num     { TokNum $$ }
    var     { TokVar $$ }
    true    { TokTrue }
    false   { TokFalse }
    '+'     { TokSum }
    '*'     { TokMult }
    '=='    { TokEq }
    '('     { TokOpenPar }
    ')'     { TokClosePar }
    if      { TokIf }
    then    { TokThen }
    else    { TokElse }
    lam     { TokLam }
    ':'     { TokColon }
    '->'    { TokArrow }
    Int     { TokTInt }
    Bool    { TokTBool }
    '&&'    { TokAnd }
    '||'    { TokOr }
    not     { TokNot }
    '<'     { TokLess }
    let     { TokLet }
    in      { TokIn }
    '='     { TokAssign }
    ','     { TokComma }
    proj    { TokProj $$ }

%right '->' else in
%right '||'
%right '&&'
%nonassoc '==' '<'
%left '+'
%left '*'

%%

Exp : Exp '+' Exp                       { Sum $1 $3 }
    | Exp '*' Exp                       { Mult $1 $3 }
    | Exp '==' Exp                      { Equal $1 $3 }
    | Exp '<' Exp                       { Less $1 $3 }
    | Exp '&&' Exp                      { And $1 $3 }
    | Exp '||' Exp                      { Or $1 $3 }
    | if Exp then Exp else Exp          { If $2 $4 $6 }
    | lam var ':' AType '->' Exp        { Lam $2 $4 $6 }
    | let var '=' Exp in Exp            { Let $2 $4 $6 }
    | App                               { $1 }

App : App Atom                          { App $1 $2 }
    | not Atom                          { Not $2 }
    | Atom                              { $1 }

Atom : num                              { Num $1 }
     | true                             { Boolean True }
     | false                            { Boolean False }
     | var                              { Var $1 }
     | '(' Exp ')'                      { $2 }
     | '(' Exp ',' Exps ')'             { Tuple ($2 : $4) }
     | Atom proj                        { Proj $1 $2 }

Exps : Exp                              { [$1] }
     | Exp ',' Exps                     { $1 : $3 }

Type : AType '->' Type                  { TFun $1 $3 }
     | AType                            { $1 }

AType : Int                             { TInt }
      | Bool                            { TBool }
      | '(' Type ')'                    { $2 }
      | '(' Type ',' Types ')'          { TTuple ($2 : $4) }

Types : Type                            { [$1] }
      | Type ',' Types                  { $1 : $3 }

{
parseError :: [Token] -> a
parseError _ = error "Erro sintatico!"
}
