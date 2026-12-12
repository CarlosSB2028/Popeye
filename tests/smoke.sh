#!/usr/bin/env bash
# Smoke test: builds and starts the whole stack with Docker Compose, checks both
# pages answer, sends votes through the poll page and checks that the worker
# moved them into PostgreSQL and that the result page counts them.
# Usage: tests/smoke.sh   (from the repository root; needs Docker + Compose)
set -euo pipefail
cd "$(dirname "$0")/.."

cleanup() { docker compose down -v >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker compose up -d --build

wait_for() {  # wait_for <url> <label>
  for _ in $(seq 1 60); do
    if curl -fs -o /dev/null "$1"; then echo "OK   $2 answers ($1)"; return 0; fi
    sleep 2
  done
  echo "FAIL $2 does not answer ($1)"; exit 1
}
wait_for http://localhost:5000/ "poll page"
wait_for http://localhost:5001/api/results "result page"

# Three voters: two for option a, one for option b.
curl -fs -o /dev/null -X POST -d "voter=smoke-1&vote=a" http://localhost:5000/
curl -fs -o /dev/null -X POST -d "voter=smoke-2&vote=a" http://localhost:5000/
curl -fs -o /dev/null -X POST -d "voter=smoke-3&vote=b" http://localhost:5000/

for _ in $(seq 1 30); do
  results=$(curl -fs http://localhost:5001/api/results || true)
  if [ "$results" = '{"a":2,"b":1}' ]; then
    echo "OK   votes reached PostgreSQL and the result page: $results"
    rows=$(docker compose exec -T db psql -U USER -d votes -tAc "SELECT COUNT(*) FROM votes")
    echo "OK   rows in the votes table: $rows"
    exit 0
  fi
  sleep 2
done
echo "FAIL expected {\"a\":2,\"b\":1}, got: ${results:-nothing}"
docker compose logs worker | tail -20
exit 1
