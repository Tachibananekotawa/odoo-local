#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
v=$1
out=/mnt/e/OdooBackups/$v/$(date +%F_%H%M%S)
mkdir -p "$out"
docker compose up -d db$v
sleep 5
trap 'docker compose up -d odoo$v' EXIT
docker compose stop odoo$v
dbs=$(docker compose exec -T db$v psql -U odoo -d postgres -Atc "select datname from pg_database where not datistemplate and datname <> 'postgres'")
for d in $dbs; do
  docker compose exec -T db$v pg_dump -U odoo -Fc "$d" > "$out/$d.dump"
done
docker run --rm -v odoo_data$v:/from:ro postgres:16 tar -C /from -czf - . > "$out/filestore.tar.gz"
tar -czf "$out/addons.tar.gz" addons$v
echo "Saved to $out"
