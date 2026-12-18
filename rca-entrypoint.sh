#!/usr/bin/env bash
set -euo pipefail
mkdir -p /data
if [ "$(id -u)" = 0 ]; then
  chown -R 1000:1000 /data
  exec setpriv --reuid=1000 --regid=1000 --clear-groups --inh-caps=-all --bounding-set=-all /usr/local/bin/neronet-entrypoint "$@"
fi
exec /usr/local/bin/neronet-entrypoint "$@"
