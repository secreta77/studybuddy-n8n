#!/usr/bin/env bash
# Starts n8n (Docker) + a free Cloudflare tunnel so Telegram can reach it over HTTPS.
# The tunnel address changes every time; n8n re-registers the Telegram webhook automatically.
set -euo pipefail
cd "$(dirname "$0")"

[ -f .env ] || { echo "Missing .env. Copy .env.example to .env and set N8N_ENCRYPTION_KEY."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is not running. Open Docker Desktop and try again."; exit 1; }
command -v cloudflared >/dev/null || { echo "Install the tunnel first: brew install cloudflared"; exit 1; }

# stop an old tunnel if there is one
[ -f .tunnel.pid ] && kill "$(cat .tunnel.pid)" 2>/dev/null || true
rm -f .tunnel.log

nohup cloudflared tunnel --no-autoupdate --url http://localhost:5678 > .tunnel.log 2>&1 &
echo $! > .tunnel.pid

URL=""
for _ in $(seq 1 40); do
  URL=$(grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' .tunnel.log | head -1 || true)
  [ -n "$URL" ] && break
  sleep 1
done
[ -n "$URL" ] || { echo "Could not get the tunnel address. See .tunnel.log"; exit 1; }

# put the public address into .env, then (re)start n8n so it registers the webhooks there
if grep -q '^WEBHOOK_URL=' .env; then
  sed -i '' "s#^WEBHOOK_URL=.*#WEBHOOK_URL=${URL}/#" .env
else
  echo "WEBHOOK_URL=${URL}/" >> .env
fi
docker compose up -d --force-recreate

echo
echo "n8n editor (local): http://localhost:5678"
echo "Public address for Telegram: ${URL}/"
