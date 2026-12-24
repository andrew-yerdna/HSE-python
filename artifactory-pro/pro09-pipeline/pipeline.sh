#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
version=${1:?Укажите версию}
echo "1. Публикация $version"
bash ../pro02-publish/publish.sh "$version"
echo "2. Деплой"
bash ../pro03-deploy/deploy.sh
echo "3. Проверка"
actual=$(cat ../pro03-deploy/deploy/VERSION)
if [[ "$version" != "$actual" ]]; then
    echo "Ожидалась версия $version, развёрнута $actual" >&2
    exit 1
fi
echo "В продуктиве версия $actual"
