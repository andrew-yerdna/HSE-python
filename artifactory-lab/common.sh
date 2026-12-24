#!/usr/bin/env bash
api=http://127.0.0.1:18081/artifactory
repo=myapp-local/myapp
auth() {
    curl -sS --netrc-file "${LAB_NETRC:?Укажите путь к netrc}" "$@"
}
