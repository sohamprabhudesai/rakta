#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi
scripts/build-tinyasr.sh
scripts/get-models.sh
mkdir -p build
blood build rakta.main -o build/rakta
exec build/rakta
