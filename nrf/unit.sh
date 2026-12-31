#!/usr/bin/env bash
# Prepares the image for one dongle. "unit.sh new light" gives a new dongle its own pairing code.
# "unit.sh update light-3f7a" puts the newest firmware into the image of a dongle and keeps its code.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/sdk-env.sh"
run python3 "$here/../tools/unit.py" nrf "$@" --builds "${BUILD_ROOT:-$HOME/build}" --matter "$MATTER"
