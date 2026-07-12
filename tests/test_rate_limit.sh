#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

test_rate_limit() {
  section "Caso 5: rate limiting"

  statuses=""
  for _ in $(seq 1 20); do
    statuses="$statuses $(http_code "$BASE_URL/limited/")"
  done

  printf "Status recebidos:%s\n" "$statuses"

  printf "%s\n" $statuses | grep -q "429" || fail "Nenhuma requisicao foi limitada com HTTP 429"

  pass "NGINX bloqueou excesso de requisicoes com HTTP 429"
}

main() {
  wait_for_nginx
  test_rate_limit

  section "Resultado"
  pass "Caso de uso de rate limiting demonstrado com sucesso"
}

main "$@"
