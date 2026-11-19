#!/usr/bin/env bash
set -Eeuo pipefail

[[ -n "${HEALTHCHECK_URL:-}" ]] || exit 0

echo "Sending backup start signal"
curl -fsS --max-time 30 --retry 5 "${HEALTHCHECK_URL}/start" > /dev/null