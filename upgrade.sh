#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
target=$1 db=$2 module=$3
docker compose run --rm -T odoo$target odoo -d "$db" -u "$module" --stop-after-init
docker compose restart odoo$target
