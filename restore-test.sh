#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
v=$1
src=$(ls -d /mnt/e/OdooBackups/$v/*/ | tail -1)
ls "$src"*.dump "$src"filestore.tar.gz "$src"addons.tar.gz
docker compose up -d db${v}t
sleep 5
docker compose stop odoo${v}t
for d in $(docker compose exec -T db${v}t psql -U odoo -d postgres -Atc "select datname from pg_database where not datistemplate and datname <> 'postgres'"); do
  docker compose exec -T db${v}t dropdb -U odoo --force "$d"
done
for f in "$src"*.dump; do
  d=$(basename "$f" .dump)
  docker compose exec -T db${v}t createdb -U odoo "$d"
  docker compose exec -T db${v}t pg_restore -U odoo -d "$d" --exit-on-error < "$f"
done
docker run --rm -i -v odoo_data${v}t:/to postgres:16 bash -c "find /to -mindepth 1 -delete && tar -C /to -xzf -" < "${src}filestore.tar.gz"
tmp=$(mktemp -d)
tar -xzf "${src}addons.tar.gz" -C "$tmp"
rm -rf addons${v}t/custom_addons
cp -a "$tmp/addons$v/custom_addons" addons${v}t/
rm -rf "$tmp"
docker compose up -d odoo${v}t
echo "Restored $src into test"
