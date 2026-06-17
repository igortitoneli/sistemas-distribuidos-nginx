#!/usr/bin/env bash

set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8080}"
COMPOSE="docker compose"

pass() {
  printf "[OK] %s\n" "$1"
}

fail() {
  printf "[ERRO] %s\n" "$1" >&2
  exit 1
}

section() {
  printf "\n=== %s ===\n" "$1"
}

http_code() {
  curl -s -o /dev/null -w "%{http_code}" "$1"
}

json_field() {
  python3 -c 'import json, sys; print(json.load(sys.stdin).get(sys.argv[1], ""))' "$1"
}

wait_for_nginx() {
  section "Preparando ambiente"
  $COMPOSE up --build -d

  for _ in $(seq 1 30); do
    if [ "$(http_code "$BASE_URL/")" = "200" ]; then
      pass "NGINX esta respondendo em $BASE_URL"
      return
    fi
    sleep 1
  done

  fail "NGINX nao respondeu em $BASE_URL"
}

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
  test_reverse_proxy
  test_load_balancing
  test_fault_tolerance
  test_cache
  test_rate_limit

  section "Resultado"
  pass "Todos os casos de uso foram demonstrados com sucesso"
}

main "$@"
