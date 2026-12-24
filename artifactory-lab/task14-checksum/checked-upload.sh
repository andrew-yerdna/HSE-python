#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
file=myapp-1.0.1.tar.gz
sum=${1:-$(shasum -a 256 "$file" | cut -d' ' -f1)}
auth -H "X-Checksum-Sha256:$sum" -T "$file" \
  -w '\nHTTP %{http_code}\n' "$api/$repo/1.0.1-checked/$file"
