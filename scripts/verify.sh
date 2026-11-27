#!/usr/bin/env bash
# 手元での点検: 問題データとエンジンのテスト、Swift の構文点検。
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== swift test"
swift test

echo "== 構文点検"
python3 scripts/check-syntax.py

echo "== ドキュメントの必須ファイル"
for f in docs/index.html docs/privacy.html docs/support.html docs/terms.html docs/app-store-metadata.md; do
  test -s "$f" || { echo "missing: $f"; exit 1; }
done
echo "OK"
