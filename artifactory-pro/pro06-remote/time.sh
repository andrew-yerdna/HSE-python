#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
jar=junit/junit/4.13.2/junit-4.13.2.jar
for n in 1 2; do
    request -f -o /dev/null -w "GET $n: HTTP %{http_code}, %{size_download} bytes, %{time_total} s\n" \
        "$ART_URL/maven-central/$jar"
done
