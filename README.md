# Interpretador do Lambda Cálculo — Trabalho Final de LP

Trabalho final da disciplina de **Linguagens de Programação** (Ciência da Computação — UFFS, Campus Chapecó, turma 2026-2, Prof. Samuel da Silva Feitosa).

O objetivo é estender o interpretador do Lambda Cálculo desenvolvido em aula com uma **funcionalidade conhecida de outra linguagem de programação**, passando por todas as etapas: análise léxica, sintática e semântica.

## Requisitos do trabalho

Ao final, o interpretador deve conter:

1. Todas as funcionalidades desenvolvidas em sala:
   - operadores aritméticos, booleanos e relacionais;
   - expressões do cálculo lambda (abstração, aplicação, variáveis);
   - operador `let`;
   - uma funcionalidade vista em aula (Tuplas, Listas, Records, Operador Fix, etc.).
2. A **funcionalidade nova** escolhida pelo grupo, implementada no lexer, no parser (Happy), na AST, no TypeChecker e no Interpreter.

**Funcionalidade escolhida:** _a definir_

### Avaliação

| Item | Pontos |
|---|---|
| Adaptação do lexer e parser com Happy | 2,0 |
| Adaptação da AST com as novas funcionalidades | 1,0 |
| Adaptação dos módulos Interpreter e TypeChecker | 3,0 |
| Exemplos de programas executáveis na linguagem | 1,0 |
| Vídeo (máx. 5 min): funcionalidade, implementação e justificativa | 1,0 |
| Explicação das etapas léxica, sintática e semântica | 2,0 |

**Prazo de entrega (código + vídeo):** 09/12/2026, às 23:59.

## Estrutura do projeto

| Arquivo | Descrição |
|---|---|
| `Lexer.hs` | Definição dos tokens, da AST (`Expr`), dos tipos (`Ty`), do analisador léxico e do pretty-printer (`showExpr`, `showTy`) |
| `Parser.y` | Gramática para o gerador de parsers **Happy** |
| `Parser.hs` | Parser gerado pelo Happy a partir de `Parser.y` (não editar à mão) |
| `TypeChecker.hs` | Verificação/inferência de tipos (`inferType`, `typecheck`) |
| `Interpreter.hs` | Substituição (`subst`), grande passo (`evalV`, `eval`), pequeno passo (`step`, `execute`) e traço de execução (`printTrace`) |
| `Main.hs` | Ponto de entrada: `lexer → parser → typecheck`, depois imprime o traço de execução e o resultado do grande passo |

## Como compilar e executar

Requisitos: [GHC](https://www.haskell.org/ghcup/) e [Happy](https://hackage.haskell.org/package/happy).

```bash
# instalar o Happy (se necessário)
cabal update
cabal install happy

# gerar o parser a partir da gramática
happy --ghc Parser.y

# compilar
ghc Main.hs -o main

# executar (o programa é lido da entrada padrão;
# use aspas simples por causa do \ dos lambdas)
echo 'let x = 2 + 3 in x * x' | ./main
```

Sempre que `Parser.y` for alterado, rode `happy --ghc Parser.y` novamente para regenerar `Parser.hs`.

## Testes

```bash
bash tests/run.sh
```

O script regenera o parser, compila o interpretador em `build/` e roda os casos de [`tests/casos.txt`](tests/casos.txt) (léxico, sintaxe e precedência, tipos, semântica, lambda/`let` e erros). Cada linha tem o formato:

```
programa ||| trecho esperado na saída
```

Além de conferir a saída, para todo programa que passa pelo type checker o script verifica se o **pequeno passo** e o **grande passo** concordam (mesmo valor final, ou os dois falham). Termina com código 0 se tudo passou e 1 caso contrário.

Para rodar outro arquivo de casos ou um binário já compilado: `CASOS=meus.txt bash tests/run.sh build/main`.

## Estado atual

| Requisito | Situação |
|---|---|
| Operadores aritméticos, booleanos e relacionais | Feito |
| Cálculo lambda (abstração, aplicação, variáveis) | Feito |
| Operador `let` | Feito |
| Funcionalidade vista em aula (Tuplas, Listas, Records, Fix…) | Pendente |
| Funcionalidade nova do grupo | Pendente |
| Exemplos de programas | Feito (ver abaixo) |

## A linguagem

### Sintaxe

| Construção | Sintaxe | Tipo |
|---|---|---|
| Inteiros | `0`, `42` | `Int` |
| Booleanos | `true`, `false` | `Bool` |
| Strings | `"texto"` (sem sequências de escape) | `String` |
| Aritméticos | `+`, `-`, `*`, `/`, `^` | `Int × Int → Int` |
| Lógicos | `&&`, `\|\|` | `Bool × Bool → Bool` |
| Menor que | `<` | `Int × Int → Bool` |
| Igualdade | `==` | `T × T → Bool`, com `T` ∈ {`Int`, `Bool`, `String`} |
| Concatenação | `++` | `String × String → String` |
| Condicional | `if c then e1 else e2` | `c : Bool`, `e1` e `e2` do mesmo tipo |
| Variável | `x`, `soma`, `n_1` | tipo dado pelo contexto |
| Abstração | `\x : Int -> corpo` | `Int → tipo do corpo` |
| Aplicação | `f a b` (= `(f a) b`) | |
| Let | `let x = e1 in e2` | tipo de `x` inferido de `e1` |
| Tipos | `Int`, `Bool`, `String`, `(Int -> Int)` | |

Precedência, da menor para a maior: `let`/lambda/`if`, `||`, `&&`, `==` e `<`, `++`, `+` e `-`, `*` e `/`, `^`, aplicação.
Na anotação de um lambda, tipos função precisam de parênteses: `\f : (Int -> Int) -> f 1`.

### Semântica

- **Pequeno passo (`step`):** os operandos são avaliados da **direita para a esquerda**. Exceção: `&&` e `||` avaliam a esquerda primeiro, com curto-circuito.
- **Aplicação e `let`:** chamada por valor. O argumento (ou a definição do `let`) é reduzido até virar valor antes da substituição.
- **Grande passo (`evalV`):** devolve `Maybe Expr`. Erros em tempo de execução, como divisão por zero, resultam em `Nothing`. No pequeno passo, a divisão por zero não tem regra, então o termo fica preso e o traço para.
- **Erros de tipo:** mostram a expressão problemática e, nas aplicações, o nome da função e a posição do argumento que falhou.
- O `let` não é recursivo.

### Limitações conhecidas

- **Overflow de inteiros:** o tipo `Int` da linguagem é o `Int` de 64 bits do Haskell, que dá a volta silenciosamente ao passar do limite (±9.223.372.036.854.775.807), sem nenhum erro. Exemplos: `2 ^ 63` → `-9223372036854775808`, `2 ^ 64` → `0`, e o literal `99999999999999999999` é lido como `7766279631452241919`.
- **Sem literais negativos:** `-1` é erro de sintaxe; escreva `0 - 1`.
- **Divisão inteira arredonda para baixo** (como o `div` do Haskell): `7 / (0 - 2)` → `-4`, não `-3`.
- **Strings sem sequências de escape:** `\n`, `\"` etc. não são interpretados; uma string não pode conter aspas.
- **O traço cresce rápido:** cada passo imprime a expressão inteira, então programas com milhares de passos geram saídas grandes (uma soma de 5000 termos gera ~73 MB de traço).

## Exemplos

```
$ echo 'let x = 2 + 3 in x * x' | ./main
Traço de execução (pequeno passo):
  0) let x = 2 + 3 in x * x
  1) let x = 5 in x * x
  2) 5 * 5
  3) 25
Resultado (grande passo):
25
```

| Programa | Resultado |
|---|---|
| `(1 + 2) * (8 / 2)` | `12` |
| `2 ^ 3 ^ 2` | `512` |
| `1 < 2 && 2 < 1 \|\| true` | `true` |
| `if "ab" == "a" ++ "b" then 1 else 2` | `1` |
| `let nome = "Ana" in "Ola, " ++ nome ++ "!"` | `"Ola, Ana!"` |
| `(\f : (Int -> Int) -> f (f 3)) (\n : Int -> n * 2)` | `12` |
| `let dobro = \n : Int -> n * 2 in let quad = \n : Int -> dobro (dobro n) in quad 5` | `20` |
| `let ehPar = \n : Int -> n - n / 2 * 2 == 0 in if ehPar 4 then "par" else "impar"` | `"par"` |
| `(1 + 1) / (2 - 2)` | `Erro em tempo de execução (ex.: divisão por zero)` |

Exemplos de erros de tipo:

```
$ echo 'let soma = \a : Int -> \b : Int -> a + b in soma 1 true' | ./main
Type error: Erro na chamada da função 'soma': o argumento 2 deve ser do tipo Int, mas recebeu Bool
  na expressão: soma 1 true

$ echo '1 == "a"' | ./main
Type error: Erro: Comparação (==) entre tipos diferentes: Int e String
  na expressão: 1 == "a"
```
