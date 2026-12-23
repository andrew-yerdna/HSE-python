#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=${1:?version}
export VERSION
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
compose=(docker compose -f docker-compose.deploy.yml)
SECONDS=0
"${compose[@]}" pull
"${compose[@]}" up -d --no-build --wait
bash scripts/verify.sh 8080 "$VERSION"
"${compose[@]}" ps
echo "Deploy $VERSION: ${SECONDS}s"
