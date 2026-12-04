{
module Parser where
import Lexer
}

%name parser
%tokentype { Token }
%error { parseError }

%token
    num     { TokNum $$ }
    str     { TokStr $$ }
    var     { TokVar $$ }
    true    { TokTrue }
    false   { TokFalse }
    '+'     { TokSum }
    '*'     { TokMult }
    '-'     { TokSub }
    '/'     { TokDiv }
    '^'     { TokExp }
    '&&'    { TokAnd }
    '||'    { TokOr }
    '<'     { TokLt }
    '=='    { TokEq }
    '++'    { TokConcat }
    if      { TokIf }
    then    { TokThen }
    else    { TokElse }
    let     { TokLet }
    in      { TokIn }
    '='     { TokAssign }
    '\\'    { TokLam }
    ':'     { TokColon }
    '->'    { TokArrow }
    Int     { TokTInt }
    Bool    { TokTBool }
    String  { TokTString }
    '('     { TokOpenPar }
    ')'     { TokClosePar }

-- Da menor para a maior precedência.
-- Lambda, let e if estendem o corpo o mais à direita possível.
%nonassoc in
%right '->'
%nonassoc else
%left '||'
%left '&&'
%left '==' '<'
%right '++'
%left '+' '-'
%left '*' '/'
%right '^'

%%

Exp : Exp '+' Exp                       { Sum $1 $3 }
    | Exp '*' Exp                       { Mult $1 $3 }
    | Exp '-' Exp                       { Sub $1 $3 }
    | Exp '/' Exp                       { Div $1 $3 }
    | Exp '^' Exp                       { Exp $1 $3 }
    | Exp '&&' Exp                      { And $1 $3 }
    | Exp '||' Exp                      { Or $1 $3 }
    | Exp '<' Exp                       { Lt $1 $3 }
    | Exp '==' Exp                      { Equal $1 $3 }
    | Exp '++' Exp                      { Concat $1 $3 }
    | if Exp then Exp else Exp          { If $2 $4 $6 }
    | '\\' var ':' AType '->' Exp       { Lam $2 $4 $6 }
    | let var '=' Exp in Exp            { Let $2 $4 $6 }
    | App                               { $1 }

-- Aplicação por justaposição: maior precedência, associativa à esquerda (f a b = (f a) b)
App : App Atom                          { App $1 $2 }
    | Atom                              { $1 }

Atom : num                              { Num $1 }
     | str                              { Str $1 }
     | true                             { Boolean True }
     | false                            { Boolean False }
     | var                              { Var $1 }
     | '(' Exp ')'                      { $2 }

-- Tipos: a seta é associativa à direita (Int -> Int -> Int = Int -> (Int -> Int)).
-- Na anotação do lambda, tipos função precisam de parênteses: \f : (Int -> Int) -> ...
Type : AType '->' Type                  { TFun $1 $3 }
     | AType                            { $1 }

AType : Int                             { TInt }
      | Bool                            { TBool }
      | String                          { TString }
      | '(' Type ')'                    { $2 }

{
parseError :: [Token] -> a
parseError []      = error "Erro sintatico: fim inesperado da entrada!"
parseError (t:_)   = error ("Erro sintatico no token: " ++ show t)
}
