#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

test_cache() {
  section "Caso 4: cache"

  cache_key="$(date +%s)"
  first_headers="$(curl -s -D - -o /dev/null "$BASE_URL/cached/?demo=$cache_key")"
  second_headers="$(curl -s -D - -o /dev/null "$BASE_URL/cached/?demo=$cache_key")"

  printf "Primeira chamada:\n%s\n" "$first_headers"
  printf "Segunda chamada:\n%s\n" "$second_headers"

  printf "%s" "$first_headers" | grep -q "X-Cache-Status: MISS" || fail "Primeira chamada nao retornou MISS"
  printf "%s" "$second_headers" | grep -q "X-Cache-Status: HIT" || fail "Segunda chamada nao retornou HIT"

  pass "NGINX armazenou a resposta em cache e respondeu a segunda chamada sem consultar o backend"
}

main() {
  wait_for_nginx
  test_cache

  section "Resultado"
  pass "Caso de uso de cache demonstrado com sucesso"
}

main "$@"
