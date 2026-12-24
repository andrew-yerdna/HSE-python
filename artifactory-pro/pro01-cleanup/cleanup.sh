#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
keep=2
list=$(versions)
[[ -n "$list" ]] || exit 0
mapfile -t releases <<< "$list"
total=${#releases[@]}
echo "До очистки ($total)"
printf '%s\n' "${releases[@]}"
for ((i=0; i<total-keep; i++)); do
    v=${releases[i]}
    if [[ -n ${CLEANUP_PREFIX:-} && $v != "$CLEANUP_PREFIX"* ]]; then
        echo "Версия $v вне заданного диапазона"
        exit 1
    fi
    request -f -X DELETE "$ART_URL/$repo/$v/" -o /dev/null
    echo "Удалено: $v"
done
echo "После очистки"
request -f "$ART_URL/api/storage/$repo/" | grep uri
