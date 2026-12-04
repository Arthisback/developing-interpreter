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
showExpr :: Expr -> String
showExpr (Num n) = show n
showExpr (Boolean True) = "true"
showExpr (Boolean False) = "false"
showExpr (Str s) = show s
showExpr (Var x) = x
showExpr (Sum e1 e2) = showBin e1 "+" e2
showExpr (Mult e1 e2) = showBin e1 "*" e2
showExpr (Sub e1 e2) = showBin e1 "-" e2
showExpr (Div e1 e2) = showBin e1 "/" e2
showExpr (Exp e1 e2) = showBin e1 "^" e2
showExpr (And e1 e2) = showBin e1 "&&" e2
showExpr (Or e1 e2) = showBin e1 "||" e2
showExpr (Lt e1 e2) = showBin e1 "<" e2
showExpr (Equal e1 e2) = showBin e1 "==" e2
showExpr (Concat e1 e2) = showBin e1 "++" e2
showExpr (Let x e1 e2) =
    "let " ++ x ++ " = " ++ showExpr e1 ++ " in " ++ showExpr e2
showExpr (If e1 e2 e3) =
    "if " ++ showExpr e1 ++ " then " ++ showExpr e2 ++ " else " ++ showExpr e3
showExpr (Lam x t body) = "(\\" ++ x ++ " : " ++ showTy t ++ " -> " ++ showExpr body ++ ")"
showExpr (App e1@(App _ _) e2) = showExpr e1 ++ " " ++ showAtom e2  -- f a b, sem parênteses
showExpr (App e1 e2) = showAtom e1 ++ " " ++ showAtom e2

showBin :: Expr -> String -> Expr -> String
showBin e1 op e2 = showAtom e1 ++ " " ++ op ++ " " ++ showAtom e2

-- Coloca parênteses em subexpressões compostas.
showAtom :: Expr -> String
showAtom e@(Num _) = showExpr e
showAtom e@(Boolean _) = showExpr e
showAtom e@(Str _) = showExpr e
showAtom e@(Var _) = showExpr e
showAtom e@(Lam _ _ _) = showExpr e
showAtom e = "(" ++ showExpr e ++ ")"

showTy :: Ty -> String
showTy TInt = "Int"
showTy TBool = "Bool"
showTy TString = "String"
showTy (TFun t1 t2) = "(" ++ showTy t1 ++ " -> " ++ showTy t2 ++ ")"
