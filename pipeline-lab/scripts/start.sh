#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
mkdir -p jcr-keys
if [[ ! -e .env ]]; then printf 'DB_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env; fi
if [[ ! -e jcr-keys/master.key ]]; then
  openssl rand -hex 32 > jcr-keys/master.key
  chmod 644 jcr-keys/master.key
fi
docker compose up -d
