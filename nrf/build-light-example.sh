#!/usr/bin/env bash
# Builds the unchanged lighting example of the Matter SDK for the nRF52840 dongle, into ~/build/light-example.
# The example brings its own Matter module, which clashes with the one of the add-on.
# So the add-on is left out of the module list. Our own applications do not need that.
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/sdk-env.sh"

modules=$(run west list -f '{abspath}' | grep -v -e '/ncs-matter$' -e '/zephyr$' | while read -r p; do
  if [ -f "$p/zephyr/module.yml" ] || [ -f "$p/zephyr/module.yaml" ] || [ -f "$p/zephyr/CMakeLists.txt" ]; then echo "$p"; fi
done | paste -sd';')
run west build -p always -b nrf52840dongle/nrf52840 --sysbuild -d "$HOME/build/light-example" \
  modules/lib/matter/examples/lighting-app/nrfconnect -- "-DZEPHYR_MODULES=$modules"
ls -l "$HOME/build/light-example/nrfconnect/zephyr/zephyr.hex"
