#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
latest=$(versions | tail -n 1)
[[ -n "$latest" ]] || { echo "Нет версий"; exit 1; }
echo "Последняя версия: $latest"
path="$repo/$latest/myapp-$latest.tar.gz"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/app.tar.gz"; rmdir "$tmp"' EXIT
request -f -o "$tmp/app.tar.gz" "$ART_URL/$path"
sum=$(request -f "$ART_URL/api/storage/$path" | python3 -c 'import json,sys; print(json.load(sys.stdin)["checksums"]["sha256"])')
echo "$sum  $tmp/app.tar.gz" | sha256sum --check --status
mkdir -p deploy
tar -xzf "$tmp/app.tar.gz" -C deploy ./VERSION ./main.py
[[ $(cat deploy/VERSION) == "$latest" ]]
echo "Развёрнута версия: $(cat deploy/VERSION)"
