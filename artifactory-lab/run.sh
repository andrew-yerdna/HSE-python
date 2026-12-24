#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source common.sh
mkdir -p results
file=myapp-1.0.0.tar.gz
url=$repo/1.0.0/$file
case "${1:-}" in
  01-02)
    docker compose ps | tee results/01.txt
    for path in router/api/v1/system/health ui/; do
      if [[ $path == ui/ ]]; then
        curl -fsS -o /dev/null -w 'UI HTTP %{http_code}\n' "http://127.0.0.1:18082/$path"
      else
        curl -fsS -w '\nHealth HTTP %{http_code}\n' "http://127.0.0.1:18082/$path"
      fi
    done | tee results/02.txt
    ;;
  05-07)
    auth -f "$api/api/repositories" | tee results/05.json
    grep -q myapp-local results/05.json
    cd task06-build-app
    mkdir -p myapp
    echo "print('hello from myapp')" > myapp/main.py
    echo '1.0.0' > myapp/VERSION
    tar -czf "$file" -C myapp .
    { ls -la "$file"; tar -tzf "$file"; python3 myapp/main.py; } | tee ../results/06.txt
    cp "$file" ../task07-upload/
    bash ../task07-upload/upload.sh | tee ../results/07.json
    ;;
  09-11)
    mkdir -p task09-download
    cd task09-download
    auth -f -O "$api/$url"
    { ls -la "$file"; tar -tzf "$file"; } | tee ../results/09.txt
    {
      echo 'Downloaded'
      shasum -a 256 "$file"
      echo 'Artifactory'
      auth -f "$api/api/storage/$url" | grep sha256 | sort -u
      cmp "$file" "../task06-build-app/$file"
      echo 'Modified copy'
      echo 'кусок мусора' >> "$file"
      shasum -a 256 "$file"
      echo 'Downloaded again'
      auth -f -O "$api/$url"
      shasum -a 256 "$file"
      cmp "$file" "../task06-build-app/$file"
    } | tee ../results/10.txt
    cd ../task06-build-app
    echo "print('hello from myapp v1.0.1')" > myapp/main.py
    echo '1.0.1' > myapp/VERSION
    tar -czf myapp-1.0.1.tar.gz -C myapp .
    auth -f -T myapp-1.0.1.tar.gz "$api/$repo/1.0.1/myapp-1.0.1.tar.gz" | tee ../results/11.json
    ;;
  12-15)
    auth -f "$api/api/storage/$url" | tee results/12-file.json
    auth -f "$api/api/storage/$repo/" | tee results/12-folder.json
    bash task13-pipe/info.sh | tee results/13.txt
    cp task06-build-app/myapp-1.0.1.tar.gz task14-checksum/
    shasum -a 256 task14-checksum/myapp-1.0.1.tar.gz | tee results/14-sum.txt
    bash task14-checksum/checked-upload.sh | tee results/14-good.txt
    bash task14-checksum/checked-upload.sh 0000 | tee results/14-bad.txt
    auth -f "$api/api/storage/$repo/1.0.1-checked/myapp-1.0.1.tar.gz" | tee results/14-after.json
    bash task15-aql/search.sh
    ;;
  *) echo 'bash run.sh {01-02|05-07|09-11|12-15}'; exit 2 ;;
esac
