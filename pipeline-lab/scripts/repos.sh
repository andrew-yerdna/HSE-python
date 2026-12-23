#!/usr/bin/env bash
set -euo pipefail
jf rt ping --server-id=lab
jf rt curl -fsS /api/repositories --server-id=lab | python3 -c '
import json,sys
repos={r["key"]:r for r in json.load(sys.stdin)}
required={"docker-staging-local":"LOCAL","docker-release-local":"LOCAL",
          "docker-ghcr":"REMOTE","docker":"VIRTUAL"}
failed=False
for key,kind in required.items():
    r=repos.get(key,{})
    ok=r.get("type")==kind and r.get("packageType","").lower()=="docker"
    print(key,kind,"OK" if ok else "Check JFrog UI")
    failed |= not ok
sys.exit(int(failed))'
