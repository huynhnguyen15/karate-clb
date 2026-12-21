#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

flutter build web --release --dart-define-from-file=config/prod.json

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cp -R build/web/. "$TMP/"
rm -rf "$TMP/.wrangler" "$TMP/.last_build_id"

HASH="$(git rev-parse --short HEAD)"

cd "$TMP"
npx -y wrangler@4 pages deploy . \
  --project-name clb-app-334c2 \
  --branch main \
  --commit-hash "$HASH" \
  --commit-message "web from $HASH" \
  --commit-dirty=true
