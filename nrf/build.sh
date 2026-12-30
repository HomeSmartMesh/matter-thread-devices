#!/usr/bin/env bash
# Builds a device for the nRF52840 dongle into ~/build/nrf-<device>. Usage: build.sh light [west options]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/sdk-env.sh"
device=${1:?which device? One of: $(ls "$here/apps" | tr '\n' ' ')}
shift
app="$here/apps/$device"
out="${BUILD_ROOT:-$HOME/build}/nrf-$device"

# The .matter file is generated from the .zap file. The build needs both.
if [ "$app/src/$device.zap" -nt "$app/src/$device.matter" ]; then
  run python3 "$MATTER/scripts/tools/zap/generate.py" --zcl "$MATTER/src/app/zap-templates/zcl/zcl.json" "$app/src/$device.zap"
  touch "$app/src/$device.matter"
fi
run west build -b nrf52840dongle/nrf52840 --sysbuild -d "$out" "$@" "$app"
ls -l "$out/$device/zephyr/zephyr.hex"
