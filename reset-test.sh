#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
v=$1
docker compose up -d db$v db${v}t
docker compose stop odoo$v odoo${v}t
sleep 5
dbs=$(docker compose exec -T db$v psql -U odoo -d postgres -Atc "select datname from pg_database where not datistemplate and datname <> 'postgres'")
for d in $dbs; do
  docker compose exec -T db${v}t dropdb -U odoo --if-exists --force "$d"
  docker compose exec -T db${v}t createdb -U odoo "$d"
  docker compose exec -T db$v pg_dump -U odoo "$d" | docker compose exec -T db${v}t psql -U odoo -q -v ON_ERROR_STOP=1 -d "$d" >/dev/null
done
docker run --rm -v odoo_data$v:/from:ro -v odoo_data${v}t:/to postgres:16 bash -c "find /to -mindepth 1 -delete && cp -a /from/. /to/"
rm -rf addons${v}t/custom_addons
cp -a addons$v/custom_addons addons${v}t/
for d in $dbs; do docker compose run --rm -T odoo${v}t odoo neutralize -d "$d"; done
docker compose up -d odoo$v odoo${v}t
