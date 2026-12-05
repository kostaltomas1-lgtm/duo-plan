#!/usr/bin/env bash
# Postavi vsetko z data/*.json:  addon/DuoPlan/Data.lua, index.html, DuoPlan.zip
# Spustenie z korena repa:  bash build/make.sh
set -euo pipefail
cd "$(dirname "$0")/.."
python3 build/gen_data.py data/S.json addon/DuoPlan/Data.lua
python3 build/build_page.py build/page.tpl.html data/S.json data/CMP.json data/items.json index.html
cp index.html "addon/DuoPlan/Duo plan.html"
rm -f DuoPlan.zip
(cd addon && zip -qrX ../DuoPlan.zip DuoPlan)
echo "hotovo: index.html, DuoPlan.zip"
