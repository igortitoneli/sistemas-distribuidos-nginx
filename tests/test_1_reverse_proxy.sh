#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

test_reverse_proxy() {
  section "Caso 1: proxy reverso"

  api_response="$(curl -s "$BASE_URL/api/info")"
  auth_response="$(curl -s "$BASE_URL/auth/info")"

  api_instance="$(printf "%s" "$api_response" | json_field instance)"
  auth_instance="$(printf "%s" "$auth_response" | json_field instance)"

  [ "$api_instance" = "api-service" ] || fail "Esperado api-service, recebido: $api_instance"
  [ "$auth_instance" = "auth-service" ] || fail "Esperado auth-service, recebido: $auth_instance"

  pass "NGINX encaminhou /api/ para api-service"
  pass "NGINX encaminhou /auth/ para auth-service"
}

main() {
  wait_for_nginx
  test_reverse_proxy

  section "Resultado"
  pass "Caso de uso de proxy reverso demonstrado com sucesso"
}

main "$@"
