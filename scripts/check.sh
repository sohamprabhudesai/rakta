#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if ! command -v blood >/dev/null 2>&1; then
    PATH="$HOME/.blood/bin:$PATH"
fi
if ! command -v blood >/dev/null 2>&1; then
    echo "error: Blood is not installed. See https://blood-lang.org" >&2
    exit 1
fi

scripts/build-tinyasr.sh
scripts/get-models.sh hi-mr-ur.tzf

blood check
blood lint
blood test
scripts/test-packs.sh &
packs=$!
scripts/test-get-models.sh
wait "$packs"
scripts/test-store.sh
scripts/test-quit.sh
