#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

test_fault_tolerance() {
  section "Caso 3: tolerancia a falhas"

  printf "Parando sd-app2 para simular falha parcial...\n"
  docker stop sd-app2 >/dev/null

  for _ in $(seq 1 6); do
    code="$(http_code "$BASE_URL/balance/")"
    [ "$code" = "200" ] || {
      docker start sd-app2 >/dev/null
      fail "Sistema retornou HTTP $code com uma instancia indisponivel"
    }
  done

  docker start sd-app2 >/dev/null
  pass "Sistema continuou respondendo mesmo com sd-app2 parado"
}

main() {
  wait_for_nginx
  test_fault_tolerance

  section "Resultado"
  pass "Caso de uso de tolerancia a falhas demonstrado com sucesso"
}

main "$@"
