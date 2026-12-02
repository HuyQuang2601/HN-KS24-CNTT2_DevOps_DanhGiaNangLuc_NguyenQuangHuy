#!/bin/sh

set -eu

docker rm -f pg-tim-kiem >/dev/null 2>&1 || true
docker run -d \
  --name pg-tim-kiem \
  --restart=unless-stopped \
  -e POSTGRES_DB=timkiem \
  -e POSTGRES_USER=tk \
  -e POSTGRES_PASSWORD=tk2026 \
  -p 5436:5432 \
  -v pgdata-tk:/var/lib/postgresql/data \
  --memory=256m \
  postgres:16-alpine
