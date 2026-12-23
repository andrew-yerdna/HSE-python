#!/usr/bin/env bash
set -euo pipefail
image=${1:?image}
version=${2:?expected version}
cmd=()
FAIL_HEALTH=true  # Negative smoke test for the lab
if [[ ${FAIL_HEALTH:-false} == true ]]; then
  cmd=(python -c 'from app import app; app.view_functions["health"]=lambda: ({"status":"error"},500); app.run(host="0.0.0.0",port=8000)')
fi
id=$(docker run -d -p 127.0.0.1:8000:8000 "$image" "${cmd[@]}")
trap 'docker rm -f "$id" >/dev/null' EXIT
bash "$(dirname "$0")/verify.sh" 8000 "$version"
