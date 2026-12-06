#!/usr/bin/env bash
# Removes the Redis container, recreates it with terraform apply, and checks the counter survived.
# Usage: scripts/persistence_demo.sh [base_url]
set -euo pipefail
cd "$(dirname "$0")/.."

BASE_URL="${1:-http://127.0.0.1:8080}"

BEFORE=$(docker exec redis redis-cli GET visits)
echo "Counter before removing Redis: ${BEFORE}"

echo "Removing the Redis container (the named volume stays) ..."
docker stop redis > /dev/null
docker rm redis > /dev/null
docker ps -a --filter name=redis --format 'Containers named redis: {{.Names}}' | grep . || echo "No container named redis exists now"
docker volume ls --filter name=redis-data

echo "Recreating it with terraform apply ..."
terraform -chdir=terraform apply -auto-approve -input=false -no-color

for i in $(seq 1 30); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' redis 2>/dev/null)" = "healthy" ] && break
  sleep 2
done

AFTER=$(docker exec redis redis-cli GET visits)
echo "Counter after Redis was recreated: ${AFTER}"
[ "${AFTER}" = "${BEFORE}" ] || { echo "FAIL: counter was not preserved (${BEFORE} -> ${AFTER})"; exit 1; }

NEXT=$(curl -fsS "${BASE_URL}/" | jq -r .visits)
echo "Next request through Flask returns visits=${NEXT}"
[ "${NEXT}" -eq $((BEFORE + 1)) ] || { echo "FAIL: expected $((BEFORE + 1))"; exit 1; }
echo "PASS: counter preserved across container removal (${BEFORE} -> ${AFTER}), next visit ${NEXT}"
