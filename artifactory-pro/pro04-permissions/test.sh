#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
url="$ART_URL/myapp-local/developer-test"
dev() {
    curl -sS --netrc-file "${DEV_NETRC:?Укажите файл developer}" \
        -w '\nHTTP %{http_code}\n' "$@" "$url/test.txt"
}
echo test | dev -T -
dev -X DELETE
request -f -X DELETE "$url/" -w 'admin DELETE HTTP %{http_code}\n'
