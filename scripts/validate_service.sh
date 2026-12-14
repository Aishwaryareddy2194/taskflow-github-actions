#!/bin/bash
set -euo pipefail
for attempt in $(seq 1 20); do
  if curl -fsS http://127.0.0.1:5000/health >/dev/null; then
    echo "TaskFlow health check passed."
    exit 0
  fi
  sleep 3
done
echo "TaskFlow did not become healthy." >&2
docker logs taskflow || true
exit 1
