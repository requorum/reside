#!/bin/sh
set -eu

CDPATH='' cd -- "$(dirname -- "$0")"
if [ ! -x ./reside-server ]; then
    printf '%s\n' 'Put reside-server next to this script and run chmod +x reside-server.' >&2
    exit 1
fi

exec ./reside-server --headless --listen 127.0.0.1:8080 "$@"
