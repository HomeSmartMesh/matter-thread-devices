#!/usr/bin/env bash
# Prepares the image for one ESP32-C6 mini board. "unit.sh new light" gives a new board its own pairing code.
# "unit.sh update light-c6-3f7a" puts the newest firmware into the image of a board and keeps its code.
# The test certificates come from the Matter SDK that is part of the Nordic SDK, Espressif's component has none.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/../nrf/sdk-env.sh"
export PATH="$HOME/.local/bin:$PATH"
uv run --no-project --with esp-matter-mfg-tool==1.0.30 --with qrcode==8.2 python "$here/../tools/unit.py" esp "$@" \
  --builds "${BUILD_ROOT:-$HOME/build}" --matter "$MATTER"
