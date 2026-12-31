#!/usr/bin/env bash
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

mkdir "$tmp/good"
for name in en-ru-uk.tzf silero_vad.onnx; do
    cp "$root/models/$name" "$tmp/good/$name"
done
RAKTA_MODELS_DIR="$tmp/good" RAKTA_MODELS_URL="file://$tmp/server" "$root/scripts/get-models.sh" > "$tmp/out" 2>&1
if grep -q "hi-mr-ur" "$tmp/out"; then
    echo "error: an extra model was downloaded without being asked for" >&2
    exit 1
fi
echo "not a model" | gzip > "$tmp/server/hi-mr-ur.tzf.gz"
if RAKTA_MODELS_DIR="$tmp/good" RAKTA_MODELS_URL="file://$tmp/server" \
    "$root/scripts/get-models.sh" hi-mr-ur.tzf > "$tmp/out" 2>&1; then
    echo "error: a corrupted extra model was accepted" >&2
    exit 1
fi
grep -q "hi-mr-ur.tzf.gz is corrupted or has changed" "$tmp/out"
if "$root/scripts/get-models.sh" none.tzf > "$tmp/out" 2>&1; then
    echo "error: an unknown model was accepted" >&2
    exit 1
fi
grep -q "none.tzf is not in scripts/models.txt" "$tmp/out"
echo "ok: extra models are downloaded only when asked for"
