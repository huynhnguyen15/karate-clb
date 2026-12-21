#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ $# -gt 1 ]]; then
  echo "Dùng: $0 [dev|prod]" >&2
  exit 1
fi

ENV="${1:-prod}"

case "$ENV" in
  prod)
    CONFIG="config/prod.json"
    PROJECT="clb-app-334c2"
    ;;
  dev)
    CONFIG="config/dev.json"
    PROJECT="kafinit-dev"
    ;;
  *)
    echo "Dùng: $0 [dev|prod]" >&2
    exit 1
    ;;
esac

flutter build web --release --dart-define-from-file="$CONFIG"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cp -R build/web/. "$TMP/"
rm -rf "$TMP/.wrangler" "$TMP/.last_build_id"

HASH="$(git rev-parse --short HEAD)"

cd "$TMP"
npx -y wrangler@4 pages deploy . \
  --project-name "$PROJECT" \
  --branch main \
  --commit-hash "$HASH" \
  --commit-message "web from $HASH" \
  --commit-dirty=true
