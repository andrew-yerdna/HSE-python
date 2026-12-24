#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../common.sh
auth -f "$api/api/storage/$repo/1.0.0/myapp-1.0.0.tar.gz" \
  | grep "sha256" | cut -d'"' -f4 | sort -u
