#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
for query in all version; do
    auth -f -X POST -H 'Content-Type: text/plain' --data-binary "@$query.aql" \
      "$api/api/search/aql" | tee "../results/15-$query.json"
done
