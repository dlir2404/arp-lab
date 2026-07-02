#!/bin/sh
# Client: calls HTTPS API every 4 seconds
SERVER="https://10.20.0.10:3443"

echo "⏳  Waiting for server..."
until curl -sfk "$SERVER/health" > /dev/null 2>&1; do sleep 1; done
echo "✅  Server ready, starting requests..."

while true; do
  echo ""
  echo "── $(date '+%H:%M:%S') ──────────────────────"
  curl -sik \
    -H "Authorization: Bearer api-key-larry-2024" \
    -H "Content-Type: application/json" \
    "$SERVER/api/profile"
  sleep 4
done
