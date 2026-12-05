#!/usr/bin/env bash
# Suíte de testes do interpretador.
#
# Uso (a partir da raiz do projeto):
#   bash tests/run.sh                 # compila e roda todos os casos
#   bash tests/run.sh caminho/main    # usa um binário já compilado
#
# Cada linha de tests/casos.txt tem o formato:
#   programa ||| trecho esperado na saída
# Linhas vazias e começadas com # são ignoradas.
#
# Além de conferir a saída, para todo programa que passa pelo type checker
# a suíte confere se o pequeno passo (último passo do traço) e o grande passo
# (evalV) concordam: mesmo valor final, ou os dois falham.

set -u
cd "$(dirname "$0")/.."

if [[ $# -ge 1 ]]; then
  BIN="$1"
else
  echo "Compilando..."
  happy --ghc Parser.y >/dev/null || exit 1
  mkdir -p build
  ghc -v0 Main.hs -outputdir build -o build/main || exit 1
  BIN=build/main
fi

CASOS="${CASOS:-tests/casos.txt}"   # outro arquivo: CASOS=meus.txt bash tests/run.sh
pass=0; fail=0; disagree=0

# É um valor? (número, booleano, string ou um único lambda)
is_value() {
  local s="$1"
  [[ "$s" =~ ^-?[0-9]+$ || "$s" == true || "$s" == false ]] && return 0
  [[ "$s" =~ ^\"[^\"]*\"$ ]] && return 0            # strings não contêm aspas
  [[ "$s" == '(\'* ]] || return 1
  # lambda: o parêntese que abre na posição 0 precisa fechar no último caractere
  local depth=0 instr=0 i c
  for (( i=0; i<${#s}; i++ )); do
    c="${s:i:1}"
    if [[ "$c" == '"' ]]; then instr=$((1-instr)); continue; fi
    (( instr )) && continue
    [[ "$c" == '(' ]] && depth=$((depth+1))
    if [[ "$c" == ')' ]]; then
      depth=$((depth-1))
      (( depth == 0 )) && { (( i == ${#s}-1 )); return; }
    fi
  done
  return 1
}

check() {
  local prog="$1" expect="$2" out code
  out=$(printf '%s' "$prog" | timeout 10 "$BIN" 2>&1)
  code=$?
  if [[ $code -eq 124 ]]; then
    echo "TIMEOUT  | $prog"; fail=$((fail+1)); return
  fi
  if grep -qF -- "$expect" <<<"$out"; then
    pass=$((pass+1))
  else
    fail=$((fail+1))
    echo "FALHOU   | $prog"
    echo "  esperado: $expect"
    echo "  obtido:   $(grep -v 'CallStack\|called at\|HasCallStack\|collectBacktraces\|toException\|^$' <<<"$out" | tail -2 | tr '\n' ' ')"
  fi

  # concordância pequeno passo x grande passo
  if grep -q "^Resultado (grande passo):" <<<"$out"; then
    local last big
    last=$(grep -E '^  [0-9]+\) ' <<<"$out" | tail -1 | sed -E 's/^  [0-9]+\) //')
    big=$(sed -n '/^Resultado (grande passo):/{n;p}' <<<"$out")
    if [[ "$big" == Erro* ]]; then
      if is_value "$last"; then
        echo "DISCORDA | $prog  (step terminou no valor '$last', evalV deu erro)"
        disagree=$((disagree+1))
      fi
    elif [[ "$last" != "$big" ]]; then
      echo "DISCORDA | $prog  (step: '$last'  evalV: '$big')"
      disagree=$((disagree+1))
    fi
  fi
}

while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  if [[ "$line" != *" ||| "* ]]; then
    echo "LINHA INVÁLIDA em $CASOS: $line"; fail=$((fail+1)); continue
  fi
  check "${line%% ||| *}" "${line##* ||| }"
done < "$CASOS"

echo
echo "passaram: $pass   falharam: $fail   pequeno/grande passo discordam: $disagree"
(( fail == 0 && disagree == 0 ))
