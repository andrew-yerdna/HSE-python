#!/usr/bin/env bash
ART_URL=${ART_URL:-http://127.0.0.1:19081/artifactory}
ART_USER=${ART_USER:-admin}
repo=myapp-local/myapp
request() {
    curl -sS -u "$ART_USER:${ART_PASSWORD:?Задайте переменную ART_PASSWORD}" "$@"
}
versions() {
    request -f "$ART_URL/api/storage/$repo/" | python3 -c '
import json, re, sys
for item in json.load(sys.stdin)["children"]:
    if item["folder"] and re.fullmatch(r"/[0-9]+\.[0-9]+\.[0-9]+", item["uri"]):
        print(item["uri"][1:])
' | sort -V
}
