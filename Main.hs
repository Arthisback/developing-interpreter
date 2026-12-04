module Main where

import Lexer
import Parser
import TypeChecker
import Interpreter

main :: IO ()
main = do
    src <- getContents
    let e = typecheck (parser (lexer src))
    putStrLn "Traço de execução (pequeno passo):"
    printTrace e
    putStrLn "Resultado (grande passo):"
    case evalV e of
      Just v  -> putStrLn (showExpr v)
      Nothing -> putStrLn "Erro em tempo de execução (ex.: divisão por zero)"
