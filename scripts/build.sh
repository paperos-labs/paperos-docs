#!/bin/sh
set -eu

# Builds both sites into ./public/:
#   ./public/            Quickstart (./content/, ./config.toml) and /terms/ (./static/terms/)
#   ./public/reference/  Full API reference (./content-reference/,
#                        ./config.toml overridden by ./config-reference.toml)
#
# Usage: ./scripts/build.sh

g_root=$(cd "$(dirname "$0")/.." && pwd)
cd "${g_root}"

rm -rf ./public/
hugo --gc --minify
hugo --gc --minify --config config.toml,config-reference.toml

# ./static/ is copied into both builds; /terms/ belongs to the Quickstart site only
rm -rf ./public/reference/terms

echo ""
echo "Built ./public/ (quickstart) and ./public/reference/ (full reference)"
