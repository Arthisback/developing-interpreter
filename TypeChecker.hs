module TypeChecker where

import Lexer

type Ctx = [(Id, Ty)]

lookupType :: Id -> Ctx -> Either String Ty
lookupType x ctx = case lookup x ctx of
  Just t -> Right t
  Nothing -> Left $ "Variável não declarada " ++ x

-- Monta a mensagem de erro incluindo a expressão problemática.
erro :: Expr -> String -> Either String Ty
erro e msg = Left (msg ++ "\n  na expressão: " ++ showExpr e)

inferType :: Ctx -> Expr -> Either String Ty
inferType _ (Num _) = Right TInt
inferType _ (Boolean _) = Right TBool
inferType _ (Str _) = Right TString
inferType ctx e@(Var x) = case lookupType x ctx of
    Right t  -> Right t
    Left msg -> erro e msg
inferType ctx (Lam x tArg body) = do
  let ctx' = (x, tArg) : ctx
  tBody <- inferType ctx' body
  return (TFun tArg tBody)
inferType ctx e@(App e1 e2) = do
    tFun <- inferType ctx e1
    tArg <- inferType ctx e2
    -- f a1 a2 ... = App (App f a1) a2: acha a função f e a posição do argumento
    let (f, anteriores) = cabecaAplicacao e1
        pos = anteriores + 1
    case tFun of
      (TFun tIn tOut) ->
        if tIn == tArg
          then Right tOut
          else erro e $ "Erro na chamada da função " ++ nomeFuncao f
                      ++ ": o argumento " ++ show pos ++ " deve ser do tipo "
                      ++ showTy tIn ++ ", mas recebeu " ++ showTy tArg
      _ | anteriores == 0 ->
            erro e $ "Erro: " ++ nomeFuncao f ++ " tem tipo " ++ showTy tFun
                   ++ " e não é uma função, mas foi aplicado a um argumento"
        | otherwise ->
            erro e $ "Erro: a função " ++ nomeFuncao f ++ " recebe apenas "
                   ++ show anteriores ++ " argumento(s), mas foi chamada com mais"
-- Let: o tipo de x é inferido a partir da definição e vale só no corpo.
inferType ctx (Let x e1 e2) = do
    t1 <- inferType ctx e1
    inferType ((x, t1) : ctx) e2
-- Aritméticos: Int x Int -> Int
inferType ctx e@(Sum e1 e2)  = binOp ctx e "Soma" TInt TInt e1 e2
inferType ctx e@(Mult e1 e2) = binOp ctx e "Multiplicação" TInt TInt e1 e2
inferType ctx e@(Sub e1 e2)  = binOp ctx e "Subtração" TInt TInt e1 e2
inferType ctx e@(Div e1 e2)  = binOp ctx e "Divisão" TInt TInt e1 e2
inferType ctx e@(Exp e1 e2)  = binOp ctx e "Exponenciação" TInt TInt e1 e2
-- Lógicos: Bool x Bool -> Bool
inferType ctx e@(And e1 e2)  = binOp ctx e "E (&&)" TBool TBool e1 e2
inferType ctx e@(Or e1 e2)   = binOp ctx e "OU (||)" TBool TBool e1 e2
-- Menor que: Int x Int -> Bool
inferType ctx e@(Lt e1 e2)   = binOp ctx e "Menor que (<)" TInt TBool e1 e2
-- Concatenação: String x String -> String
inferType ctx e@(Concat e1 e2) = binOp ctx e "Concatenação (++)" TString TString e1 e2
-- Igualdade: T x T -> Bool, para T em {Int, Bool, String}
inferType ctx e@(Equal e1 e2) = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 /= t2
      then erro e $ "Erro: Comparação (==) entre tipos diferentes: "
                    ++ showTy t1 ++ " e " ++ showTy t2
      else if t1 `notElem` [TInt, TBool, TString]
             then erro e $ "Erro: Não é possível comparar valores do tipo " ++ showTy t1
             else Right TBool
inferType ctx e@(If e1 e2 e3) = do
    tCond <- inferType ctx e1
    tThen <- inferType ctx e2
    tElse <- inferType ctx e3
    if tCond /= TBool
      then erro e "Erro: a condição do 'if' deve ser Booleana"
      else if tThen /= tElse
             then erro e $ "Erro: Ramos do 'if' devem ter o mesmo tipo ("
                           ++ showTy tThen ++ " e " ++ showTy tElse ++ ")"
             else Right tThen

-- Operador binário que exige os dois operandos do tipo tIn e resulta em tOut.
binOp :: Ctx -> Expr -> String -> Ty -> Ty -> Expr -> Expr -> Either String Ty
binOp ctx e nome tIn tOut e1 e2 = do
    t1 <- inferType ctx e1
    t2 <- inferType ctx e2
    if t1 == tIn && t2 == tIn
      then Right tOut
      else erro e $ "Erro: " ++ nome ++ " exige dois valores do tipo " ++ showTy tIn
                    ++ ", mas recebeu " ++ showTy t1 ++ " e " ++ showTy t2

-- Separa a função sendo chamada e quantos argumentos já foram aplicados a ela.
cabecaAplicacao :: Expr -> (Expr, Int)
cabecaAplicacao (App e1 _) = let (f, n) = cabecaAplicacao e1 in (f, n + 1)
cabecaAplicacao e          = (e, 0)

-- Nome legível da função: o identificador, ou a própria expressão se for anônima.
nomeFuncao :: Expr -> String
nomeFuncao (Var f)       = "'" ++ f ++ "'"
nomeFuncao f@(Lam _ _ _) = "anônima " ++ showExpr f
nomeFuncao f             = "'" ++ showExpr f ++ "'"

typecheck :: Expr -> Expr
typecheck e = case inferType [] e of
                Right _  -> e
                Left err -> error ("Type error: " ++ err)
