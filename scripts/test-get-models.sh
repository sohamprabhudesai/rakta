#!/usr/bin/env bash
# Tests that get-models.sh refuses a corrupted file. Uses no network.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/server"
for name in en-ru-uk.tzf silero_vad.onnx; do
    echo "not a model" | gzip > "$tmp/server/$name.gz"
done

if RAKTA_MODELS_DIR="$tmp/models" RAKTA_MODELS_URL="file://$tmp/server" \
    "$root/scripts/get-models.sh" > "$tmp/out" 2>&1; then
    echo "error: a corrupted model was accepted" >&2
    exit 1
fi
grep -q "en-ru-uk.tzf.gz is corrupted or has changed" "$tmp/out"
if [[ -n "$(ls -A "$tmp/models")" ]]; then
    echo "error: files were left behind after a failed check" >&2
    exit 1
fi
echo "ok: corrupted models are refused"
