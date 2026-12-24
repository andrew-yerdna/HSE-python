#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
file=myapp-1.2.0.tar.gz
path="myapp/1.2.0/$file"
dev="$ART_URL/myapp-dev-local/$path"
prod="$ART_URL/myapp-prod-local/$path"
checksum() {
    python3 -c 'import json,sys; print(json.load(sys.stdin)["checksums"]["sha256"])'
}
devsum=$(request -f -T "../pro02-publish/$file" "$dev" | checksum)
request -f -o promo.tar.gz "$dev"
echo "$devsum  promo.tar.gz" | sha256sum -c -
prodsum=$(request -f -H "X-Checksum-Sha256:$devsum" -T promo.tar.gz "$prod" | checksum)
echo "dev   $devsum"
echo "prod  $prodsum"
sha256sum promo.tar.gz
[[ "$devsum" == "$prodsum" ]]
