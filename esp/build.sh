#!/usr/bin/env bash
# Builds a device for the ESP32-C6 mini board into ~/build/esp-<device>. Usage: build.sh light [idf.py arguments]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
device=${1:?which device? One of: $(ls "$here/apps" | tr '\n' ' ')}
shift
[ -d "$here/apps/$device" ] || { echo "No device $device"; exit 1; }
out="${BUILD_ROOT:-$HOME/build}/esp-$device"

# ESP-IDF puts the downloaded components next to the source. A copy keeps them out of the repository and off the slow Windows disk.
src="$out/src"
mkdir -p "$src/esp/apps"
rm -rf "$src/common" "$src/esp/common" "$src/esp/apps/$device/main" "$src/esp/apps/$device/sdkconfig"
cp -rp "$here/../common" "$src/"
cp -rp "$here/common" "$src/esp/"
cp -rp "$here/apps/$device" "$src/esp/apps/"

set +u
. "${SDK_ROOT:-$HOME/sdk}/espressif/activate.sh" > /dev/null
set -u
idf.py -C "$src/esp/apps/$device" -B "$out/build" "${@:-build}"
ls -l "$out/build/$device.bin"
