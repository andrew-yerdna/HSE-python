#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
version=1.0.0
file=myapp-$version.tar.gz
auth -f -T "$file" "$api/$repo/$version/$file"
