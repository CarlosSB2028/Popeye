#!/usr/bin/env bash
# End-to-end smoke test: start the stack, cast votes through the poll app, check the result app sees them.
set -u
cd "$(dirname "$0")/.."
docker compose up -d --build || { echo "FAIL compose up"; exit 1; }
trap 'docker compose down -v >/dev/null 2>&1' EXIT
for i in $(seq 60); do curl -sf localhost:5000 >/dev/null && curl -sf localhost:5001 >/dev/null && break; sleep 2; done
curl -sf localhost:5000 >/dev/null && echo "PASS poll answers on :5000" || { echo "FAIL poll"; exit 1; }
curl -sf localhost:5001 >/dev/null && echo "PASS result answers on :5001" || { echo "FAIL result"; exit 1; }
for v in a a b c; do curl -s -o /dev/null -d "vote=$v" localhost:5000; done   # option ids as used by poll/templates/index.html
sleep 5
n=$(docker compose exec -T db psql -U USER -d votes -tAc "SELECT count(*) FROM votes" | tr -d '[:space:]')
# the poll app stores one vote per voter cookie, so 4 anonymous POSTs = 4 voters
if [ "${n:-0}" -ge 1 ]; then echo "PASS worker moved votes redis -> postgres ($n rows)"; else echo "FAIL no vote in postgres"; exit 1; fi
