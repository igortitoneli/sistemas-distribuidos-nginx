#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

test_load_balancing() {
  section "Caso 2: balanceamento de carga"

  instances=""
  for _ in $(seq 1 9); do
    response="$(curl -s "$BASE_URL/balance/")"
    instance="$(printf "%s" "$response" | json_field instance)"
    instances="$instances $instance"
  done

  printf "Instancias chamadas:%s\n" "$instances"

  distinct_count="$(printf "%s\n" $instances | sort -u | wc -l | tr -d ' ')"
  [ "$distinct_count" -ge 2 ] || fail "Balanceamento nao distribuiu entre multiplas instancias"

  pass "NGINX distribuiu requisicoes entre replicas do backend"
}

main() {
  wait_for_nginx
  test_load_balancing

  section "Resultado"
  pass "Caso de uso de balanceamento de carga demonstrado com sucesso"
}

main "$@"
