#!/usr/bin/env bash
# Stops the tunnel and n8n. Your data stays in the Docker volume.
cd "$(dirname "$0")"
[ -f .tunnel.pid ] && kill "$(cat .tunnel.pid)" 2>/dev/null || true
rm -f .tunnel.pid
docker compose stop
echo "Stopped. Start again with ./start.sh"
