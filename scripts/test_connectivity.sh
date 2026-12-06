#!/usr/bin/env bash
# Checks that the Flask container talks to the Redis container by name.
# Usage: scripts/test_connectivity.sh [base_url]
set -euo pipefail

BASE_URL="${1:-http://127.0.0.1:8080}"

echo "Waiting for ${BASE_URL}/health ..."
for i in $(seq 1 30); do
  curl -fsS "${BASE_URL}/health" > health.log 2>/dev/null && break
  [ "$i" -eq 30 ] && { echo "FAIL: /health never returned 200"; exit 1; }
  sleep 2
done
echo "Health response: $(cat health.log)"

echo "Flask is configured with REDIS_HOST=$(docker exec flask-app printenv REDIS_HOST)"
echo "Name lookup inside the Flask container:"
docker exec flask-app getent hosts redis
echo "Redis published ports on the host (none expected): '$(docker port redis)'"

echo "Calling / three times:"
LAST=0
for i in 1 2 3; do
  RESP=$(curl -fsS "${BASE_URL}/")
  echo "  $RESP"
  V=$(echo "$RESP" | jq -r .visits)
  [ "$V" -gt "$LAST" ] || { echo "FAIL: counter did not increase"; exit 1; }
  LAST=$V
done

REDIS_VALUE=$(docker exec redis redis-cli GET visits)
echo "redis-cli GET visits (inside the redis container): ${REDIS_VALUE}"
[ "${REDIS_VALUE}" = "${LAST}" ] || { echo "FAIL: Redis value differs from the app counter"; exit 1; }
echo "Redis appendonly setting: $(docker exec redis redis-cli CONFIG GET appendonly | tr '\n' ' ')"
echo "PASS: Flask reached Redis by name and the counter is stored in Redis (visits=${LAST})"
