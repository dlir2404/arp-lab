#!/bin/sh
# Client: gọi API mỗi 4 giây với Authorization header
SERVER="http://10.10.0.10:3000"

echo "⏳  Đợi server sẵn sàng..."
until curl -sf "$SERVER/health" > /dev/null 2>&1; do sleep 1; done
echo "✅  Server ready, bắt đầu gửi request..."

while true; do
  echo ""
  echo "── $(date '+%H:%M:%S') ──────────────────────"
  curl -si \
    -H "Authorization: Bearer api-key-larry-2024" \
    -H "Content-Type: application/json" \
    "$SERVER/api/profile"
  sleep 4
done
