#!/usr/bin/env bash
set -euo pipefail

export KEY_ID="${APP_STORE_CONNECT_KEY_ID:-}"
export ISSUER_ID="${APP_STORE_CONNECT_ISSUER_ID:-}"
export PRIVATE_KEY="${APP_STORE_CONNECT_PRIVATE_KEY:-}"
export TEAM_ID="${APPLE_TEAM_ID:-}"
export BUILD_NUMBER="${GITHUB_RUN_NUMBER:-1}"

bash scripts/ci-testflight.sh
