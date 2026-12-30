#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
v=$1 db=$2
src=addons${v}t/custom_addons
mods=()
for f in $src/*/__manifest__.py; do mods+=("$(basename "$(dirname "$f")")"); done
list=$(IFS=,; echo "${mods[*]}")
echo "Modules to promote to Odoo $v stable: $list"
read -p "Continue? [y/N] " ok
[ "$ok" = y ] || exit 0
./backup.sh $v
stamp=$(date +%F_%H%M%S)
mkdir -p backup/$v/$stamp
for m in "${mods[@]}"; do
  [ ! -d addons$v/custom_addons/$m ] || mv addons$v/custom_addons/$m backup/$v/$stamp/
  cp -r $src/$m addons$v/custom_addons/
done
docker compose run --rm -T odoo$v odoo -d "$db" -i "$list" -u "$list" --stop-after-init
docker compose restart odoo$v
