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
subst (Sub e1 e2) x v = Sub (subst e1 x v) (subst e2 x v)
subst (Div e1 e2) x v = Div (subst e1 x v) (subst e2 x v)
subst (Exp e1 e2) x v = Exp (subst e1 x v) (subst e2 x v)
subst (And e1 e2) x v = And (subst e1 x v) (subst e2 x v)
subst (Or e1 e2) x v = Or (subst e1 x v) (subst e2 x v)
subst (Lt e1 e2) x v = Lt (subst e1 x v) (subst e2 x v)
subst (Equal e1 e2) x v = Equal (subst e1 x v) (subst e2 x v)
subst (Concat e1 e2) x v = Concat (subst e1 x v) (subst e2 x v)
subst (If e1 e2 e3) x v = If (subst e1 x v) (subst e2 x v) (subst e3 x v)
-- O let liga y no corpo: se y == x, o x do corpo é outro (sombreado).
subst (Let y e1 e2) x v
  | x == y    = Let y (subst e1 x v) e2
  | otherwise = Let y (subst e1 x v) (subst e2 x v)
subst e _ _ = e

isValue :: Expr -> Bool
isValue (Num _)       = True
isValue (Boolean _)   = True
isValue (Str _)       = True
isValue (Lam _ _ _)   = True
isValue _             = False

-- ===================== Grande passo =====================

-- Versão só para inteiros (exercício anterior): Nothing na divisão por zero.
eval :: Expr -> Maybe Int
eval e = case evalV e of
           Just (Num n) -> Just n
           _            -> Nothing

-- Versão geral: devolve o valor final (Num, Boolean, Str ou Lam).
-- Nothing = erro em tempo de execução (ex.: divisão por zero).
-- Os padrões `Num n1 <- ...` falham para Nothing (MonadFail do Maybe).
evalV :: Expr -> Maybe Expr
evalV e | isValue e = Just e
evalV (Sum e1 e2)  = arith (+) e1 e2
evalV (Mult e1 e2) = arith (*) e1 e2
evalV (Sub e1 e2)  = arith (-) e1 e2
evalV (Div e1 e2) = do
    Num v1 <- evalV e1
    Num v2 <- evalV e2
    if v2 == 0 then Nothing else Just (Num (v1 `div` v2))
evalV (Exp e1 e2) = do
    Num v1 <- evalV e1
    Num v2 <- evalV e2
    if v2 < 0 then Nothing else Just (Num (v1 ^ v2))
evalV (And e1 e2) = do            -- curto-circuito
    Boolean b1 <- evalV e1
    if b1 then evalV e2 else Just (Boolean False)
evalV (Or e1 e2) = do             -- curto-circuito
    Boolean b1 <- evalV e1
    if b1 then Just (Boolean True) else evalV e2
evalV (Lt e1 e2) = do
    Num v1 <- evalV e1
    Num v2 <- evalV e2
    Just (Boolean (v1 < v2))
evalV (Equal e1 e2) = do          -- funciona para Int, Bool e String
    v1 <- evalV e1
    v2 <- evalV e2
    Just (Boolean (v1 == v2))
evalV (Concat e1 e2) = do
    Str s1 <- evalV e1
    Str s2 <- evalV e2
    Just (Str (s1 ++ s2))
evalV (Let x e1 e2) = do
    v <- evalV e1
    evalV (subst e2 x v)
evalV (If e1 e2 e3) = do
    Boolean c <- evalV e1
    if c then evalV e2 else evalV e3
evalV (App e1 e2) = do
    Lam x _ body <- evalV e1
    v <- evalV e2
    evalV (subst body x v)
evalV _ = Nothing

arith :: (Int -> Int -> Int) -> Expr -> Expr -> Maybe Expr
arith op e1 e2 = do
    Num v1 <- evalV e1
    Num v2 <- evalV e2
    Just (Num (v1 `op` v2))

-- ===================== Pequeno passo =====================

-- Avaliação da DIREITA para a ESQUERDA: primeiro reduz o operando da direita
-- até virar valor, depois o da esquerda. Exceção: && e || avaliam a esquerda
-- primeiro, por causa do curto-circuito.
step :: Expr -> Expr
step (Sum (Num n1) (Num n2)) = Num (n1 + n2)
step (Sum e1 (Num n2)) = Sum (step e1) (Num n2)
step (Sum e1 e2) = Sum e1 (step e2)
step (Mult (Num n1) (Num n2)) = Num (n1 * n2)
step (Mult e1 (Num n2)) = Mult (step e1) (Num n2)
step (Mult e1 e2) = Mult e1 (step e2)
step (Sub (Num n1) (Num n2)) = Num (n1 - n2)
step (Sub e1 (Num n2)) = Sub (step e1) (Num n2)
step (Sub e1 e2) = Sub e1 (step e2)
-- Divisão por zero não tem regra: o termo fica preso (stuck) e execute para.
step (Div (Num n1) (Num n2)) | n2 /= 0 = Num (n1 `div` n2)
step (Div e1 (Num n2)) = Div (step e1) (Num n2)
step (Div e1 e2) = Div e1 (step e2)
step (Exp (Num n1) (Num n2)) | n2 >= 0 = Num (n1 ^ n2)
step (Exp e1 (Num n2)) = Exp (step e1) (Num n2)
step (Exp e1 e2) = Exp e1 (step e2)
-- E / OU com curto-circuito
step (And (Boolean True) e2) = e2
step (And (Boolean False) _) = Boolean False
step (And e1 e2) = And (step e1) e2
step (Or (Boolean True) _) = Boolean True
step (Or (Boolean False) e2) = e2
step (Or e1 e2) = Or (step e1) e2
-- Menor que
step (Lt (Num n1) (Num n2)) = Boolean (n1 < n2)
step (Lt e1 (Num n2)) = Lt (step e1) (Num n2)
step (Lt e1 e2) = Lt e1 (step e2)
-- Igualdade entre valores de qualquer tipo comparável (Int, Bool, String)
step (Equal e1 e2)
  | isValue e1 && isValue e2 = Boolean (e1 == e2)
  | isValue e2               = Equal (step e1) e2
  | otherwise                = Equal e1 (step e2)
-- Concatenação de strings
step (Concat (Str s1) (Str s2)) = Str (s1 ++ s2)
step (Concat e1 (Str s2)) = Concat (step e1) (Str s2)
step (Concat e1 e2) = Concat e1 (step e2)
-- If: reduz a condição até virar booleano, depois escolhe o ramo.
-- Let: reduz a definição até virar valor, depois substitui no corpo.
step (Let x v e2) | isValue v = subst e2 x v
step (Let x e1 e2) = Let x (step e1) e2
step (If (Boolean True) e2 _) = e2
step (If (Boolean False) _ e3) = e3
step (If e1 e2 e3) = If (step e1) e2 e3
-- Aplicação em chamada por valor (como o evalV), também da direita para a
-- esquerda: primeiro reduz o argumento, depois a função, e só então substitui.
step (App (Lam x _ body) v) | isValue v = subst body x v
step (App e1 e2)
  | isValue e2 = App (step e1) e2
  | otherwise  = App e1 (step e2)
step e = e

execute :: Expr -> [Expr]
execute e | step e == e = [e]
          | otherwise   = e : execute (step e)

-- Visualização do traço de execução: uma linha por passo.
printTrace :: Expr -> IO ()
printTrace e = mapM_ putStrLn (zipWith fmt [0 :: Int ..] (execute e))
  where fmt i x = "  " ++ show i ++ ") " ++ showExpr x
