#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/.docker/bin:/Applications/Docker.app/Contents/Resources/bin:$PATH"

if ! command -v docker >/dev/null 2>&1; then
  echo "Install Docker Desktop for Mac first, then rerun this script."
  exit 1
fi
if ! docker compose version >/dev/null 2>&1; then
  echo "Docker Compose v2 is required. Update Docker Desktop and try again."
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  echo "Starting Docker Desktop..."
  open -a Docker || { echo "Open Docker Desktop and try again."; exit 1; }
  for ((attempt=0; attempt<120; attempt++)); do
    docker info >/dev/null 2>&1 && break
    sleep 3
  done
  docker info >/dev/null 2>&1 || { echo "Docker did not start. Finish Docker Desktop setup and retry."; exit 1; }
fi

if [[ ! -f .env ]]; then
  umask 077
  {
    printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 32)"
    printf 'JWT_ACCESS_SECRET=%s\n' "$(openssl rand -hex 32)"
    printf 'JWT_REFRESH_SECRET=%s\n' "$(openssl rand -hex 32)"
  } > .env
fi

echo "Building and starting AgriMove..."
if ! docker compose up --build -d --wait --wait-timeout 600; then
  docker compose logs --tail 80
  echo "Startup failed. See the logs above."
  exit 1
fi
echo "AgriMove is ready at http://localhost:5173"
echo "Local email inbox: http://localhost:8025"
open "http://localhost:5173"
