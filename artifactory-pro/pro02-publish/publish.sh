#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
version=${1:?Укажите версию}
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ || ! -f myapp/main.py || $(cat myapp/VERSION) != "$version" ]]; then
    echo "Ошибка публикации: нет исходников версии $version в myapp" >&2
    exit 1
fi
file=myapp-$version.tar.gz
tar -czf "$file" -C myapp .
sum=$(sha256sum "$file" | cut -d' ' -f1)
url="$ART_URL/$repo/$version/$file"
code=$(curl -sS -u "$ART_USER:$PASSWORD" -o /dev/null -w '%{http_code}' \
    -H "X-Checksum-Sha256:$sum" -T "$file" "$url")
if [[ $code != 201 ]]; then
    echo "Ошибка публикации: HTTP $code" >&2
    exit 1
fi
download=$(request -f "$url" | sha256sum | cut -d' ' -f1)
[[ $download == "$sum" ]] || { echo "SHA-256 не совпадает"; exit 1; }
echo "Опубликовано: $repo/$version/$file (HTTP $code)"
echo "SHA-256 после скачивания совпадает: $sum"
