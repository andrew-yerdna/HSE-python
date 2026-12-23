#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
v=${1:?version}
[[ $v =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
source="localhost:8081/docker/${OWNER:-andrew-yerdna}/pipeline-lab:$v"
stage="localhost:8081/docker-staging-local/pipeline-lab:$v"
if [[ ${LOCAL_LAB:-0} == 1 ]]; then
  source="pipeline-lab:$v"
else
  docker pull "$source"
fi
docker tag "$source" "$stage"
docker push "$stage"
docker pull "$stage"
bash scripts/smoke.sh "$stage" "$v"
jf rt docker-promote pipeline-lab docker-staging-local docker-release-local \
  --source-tag="$v" --target-tag="$v" --copy=true --server-id=lab
jf rt search "docker-release-local/pipeline-lab/$v/*" --server-id=lab
docker pull "localhost:8081/docker-release-local/pipeline-lab:$v"
test "$(docker image inspect -f '{{.Id}}' "$stage")" = \
     "$(docker image inspect -f '{{.Id}}' "localhost:8081/docker-release-local/pipeline-lab:$v")"
