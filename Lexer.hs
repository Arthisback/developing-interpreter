module Lexer where

import Data.Char (isDigit, isSpace, isAlpha, isAlphaNum)

type Id = String

data Token = TokNum Int
           | TokStr String
           | TokTrue
           | TokFalse
           | TokSum
           | TokMult
           | TokSub
           | TokDiv
           | TokExp
           | TokAnd
           | TokOr
           | TokLt
           | TokEq
           | TokConcat
           | TokIf
           | TokThen
           | TokElse
           | TokLet
           | TokIn
           | TokAssign
           | TokOpenPar
           | TokClosePar
           | TokVar Id
           | TokLam
           | TokColon
           | TokArrow
           | TokTInt
           | TokTBool
           | TokTString
           deriving (Show, Eq)

data Expr = Num Int
          | Boolean Bool
          | Str String
          | Sum Expr Expr
          | Mult Expr Expr
          | Sub Expr Expr
          | Div Expr Expr
          | Exp Expr Expr
          | And Expr Expr
          | Or Expr Expr
          | Lt Expr Expr
          | Equal Expr Expr
          | Concat Expr Expr
          | If Expr Expr Expr
          | Let Id Expr Expr
          | Var Id
          | Lam Id Ty Expr
          | App Expr Expr
          deriving (Show, Eq)

data Ty = TInt
        | TBool
        | TString
        | TFun Ty Ty
        deriving (Show, Eq)

lexer :: String -> [Token]
lexer [] = []
lexer ('+':'+':cs) = TokConcat : lexer cs
lexer ('&':'&':cs) = TokAnd : lexer cs
lexer ('|':'|':cs) = TokOr : lexer cs
lexer ('=':'=':cs) = TokEq : lexer cs
lexer ('=':cs) = TokAssign : lexer cs
lexer ('-':'>':cs) = TokArrow : lexer cs
lexer ('\\':cs) = TokLam : lexer cs
lexer (':':cs) = TokColon : lexer cs
lexer ('+':cs) = TokSum : lexer cs
lexer ('*':cs) = TokMult : lexer cs
lexer ('-':cs) = TokSub : lexer cs
lexer ('/':cs) = TokDiv : lexer cs
lexer ('^':cs) = TokExp : lexer cs
lexer ('<':cs) = TokLt : lexer cs
lexer ('(':cs) = TokOpenPar : lexer cs
lexer (')':cs) = TokClosePar : lexer cs
lexer ('"':cs) = lexStr cs
lexer (c:cs) | isSpace c = lexer cs
             | isDigit c = lexNum (c:cs)
             | isAlpha c = lexKw (c:cs)
             | otherwise = error ("Erro lexico: caracter invalido '" ++ [c] ++ "'")

lexNum :: String -> [Token]
lexNum cs = case span isDigit cs of
              (numStr, rest) -> TokNum (read numStr) : lexer rest

-- String literal: tudo até a próxima aspa (sem sequências de escape).
lexStr :: String -> [Token]
lexStr cs = case span (/= '"') cs of
              (s, '"':rest) -> TokStr s : lexer rest
              _             -> error "Erro lexico: string nao terminada"

-- Palavras reservadas, nomes de tipos ou identificadores (variáveis).
lexKw :: String -> [Token]
lexKw cs = case span isIdChar cs of
             ("true", rest)   -> TokTrue : lexer rest
             ("false", rest)  -> TokFalse : lexer rest
             ("if", rest)     -> TokIf : lexer rest
             ("then", rest)   -> TokThen : lexer rest
             ("else", rest)   -> TokElse : lexer rest
             ("let", rest)    -> TokLet : lexer rest
             ("in", rest)     -> TokIn : lexer rest
             ("Int", rest)    -> TokTInt : lexer rest
             ("Bool", rest)   -> TokTBool : lexer rest
             ("String", rest) -> TokTString : lexer rest
             (w, rest)        -> TokVar w : lexer rest
  where isIdChar c = isAlphaNum c || c == '_'

-- Pretty-printer da AST (usado no traço de execução e nas mensagens de erro).
-- Monta o texto com ShowS (funções String -> String) para que o custo seja
-- linear no tamanho da expressão; com (++) aninhado ficava quadrático e o
-- traço de expressões longas demorava muito.
showExpr :: Expr -> String
showExpr e = showsExpr e ""

showsExpr :: Expr -> ShowS
showsExpr (Num n) = shows n
showsExpr (Boolean True) = showString "true"
showsExpr (Boolean False) = showString "false"
-- Strings aparecem como foram escritas (sem escapar acentos ou \).
showsExpr (Str s) = showChar '"' . showString s . showChar '"'
showsExpr (Var x) = showString x
showsExpr (Sum e1 e2) = showsBin e1 "+" e2
showsExpr (Mult e1 e2) = showsBin e1 "*" e2
showsExpr (Sub e1 e2) = showsBin e1 "-" e2
showsExpr (Div e1 e2) = showsBin e1 "/" e2
showsExpr (Exp e1 e2) = showsBin e1 "^" e2
showsExpr (And e1 e2) = showsBin e1 "&&" e2
showsExpr (Or e1 e2) = showsBin e1 "||" e2
showsExpr (Lt e1 e2) = showsBin e1 "<" e2
showsExpr (Equal e1 e2) = showsBin e1 "==" e2
showsExpr (Concat e1 e2) = showsBin e1 "++" e2
showsExpr (Let x e1 e2) =
    showString "let " . showString x . showString " = " . showsExpr e1
    . showString " in " . showsExpr e2
showsExpr (If e1 e2 e3) =
    showString "if " . showsExpr e1 . showString " then " . showsExpr e2
    . showString " else " . showsExpr e3
showsExpr (Lam x t body) =
    showString "(\\" . showString x . showString " : " . showString (showTy t)
    . showString " -> " . showsExpr body . showChar ')'
showsExpr (App e1@(App _ _) e2) = showsExpr e1 . showChar ' ' . showsAtom e2  -- f a b, sem parênteses
showsExpr (App e1 e2) = showsAtom e1 . showChar ' ' . showsAtom e2

showsBin :: Expr -> String -> Expr -> ShowS
showsBin e1 op e2 =
    showsAtom e1 . showChar ' ' . showString op . showChar ' ' . showsAtom e2

-- Coloca parênteses em subexpressões compostas.
showsAtom :: Expr -> ShowS
showsAtom e@(Num _) = showsExpr e
showsAtom e@(Boolean _) = showsExpr e
showsAtom e@(Str _) = showsExpr e
showsAtom e@(Var _) = showsExpr e
showsAtom e@(Lam _ _ _) = showsExpr e
showsAtom e = showChar '(' . showsExpr e . showChar ')'

showTy :: Ty -> String
showTy TInt = "Int"
showTy TBool = "Bool"
showTy TString = "String"
showTy (TFun t1 t2) = "(" ++ showTy t1 ++ " -> " ++ showTy t2 ++ ")"
