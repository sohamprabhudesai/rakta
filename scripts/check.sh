#!/usr/bin/env bash
# Checks, lints and tests everything.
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
scripts/get-models.sh

blood check
blood lint
blood test
scripts/test-get-models.sh
