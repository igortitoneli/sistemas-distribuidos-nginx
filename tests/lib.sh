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
