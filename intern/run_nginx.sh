#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

docker rm -f web-static >/dev/null 2>&1 || true
docker run -d \
  --name web-static \
  --restart=on-failure:3 \
  -p 8084:80 \
  -v "$ROOT/intern/site:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
