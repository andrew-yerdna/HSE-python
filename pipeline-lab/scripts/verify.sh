#!/usr/bin/env bash
set -euo pipefail
url="http://127.0.0.1:$1"
for path in /health /; do
  data=$(curl -fsS --retry 5 --retry-delay 1 --retry-all-errors --max-time 4 "$url$path")
  echo "$data"
  python3 -c 'import json,sys
d=json.load(sys.stdin)
ok=d=={"status":"ok"} if sys.argv[1]=="/health" else d.get("version")==sys.argv[2]
if not ok: raise SystemExit("Unexpected response")' "$path" "$2" <<< "$data"
done
