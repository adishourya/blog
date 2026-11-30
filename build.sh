#!/usr/bin/env bash
# Build the whole site into dist/ using Typst's (experimental) HTML bundle export,
# then export every guide as Markdown and PDF (export.py; PDF needs Chrome/Chromium).
set -euo pipefail
cd "$(dirname "$0")"
rm -rf dist
typst compile --features html,bundle --format bundle main.typ dist/
python3 export.py dist
echo "Built: $(find dist -type f | wc -l) files in dist/"
