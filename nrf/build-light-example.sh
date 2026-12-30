#!/usr/bin/env bash
# Builds the unchanged lighting example of the Matter SDK for the nRF52840 dongle, into ~/build/light.
# The example brings its own Matter module, which clashes with the one of the add-on.
# So the add-on is left out of the module list. Our own applications do not need that.
set -euo pipefail
NCS=v3.4.0
ROOT="${SDK_ROOT:-$HOME/sdk}/nordic"
WS="$ROOT/ncs-matter-v1.0.1"
export NRFUTIL_HOME="$ROOT/nrfutil/home"
export ZAP_INSTALL_PATH="$WS/modules/lib/matter/.zap-install"
run() { "$ROOT/nrfutil/nrfutil" sdk-manager toolchain launch --ncs-version "$NCS" --chdir "$WS" -- "$@"; }

modules=$(run west list -f '{abspath}' | grep -v -e '/ncs-matter$' -e '/zephyr$' | while read -r p; do
  if [ -f "$p/zephyr/module.yml" ] || [ -f "$p/zephyr/module.yaml" ] || [ -f "$p/zephyr/CMakeLists.txt" ]; then echo "$p"; fi
done | paste -sd';')
run west build -p always -b nrf52840dongle/nrf52840 --sysbuild -d "$HOME/build/light" \
  modules/lib/matter/examples/lighting-app/nrfconnect -- "-DZEPHYR_MODULES=$modules"
ls -l "$HOME/build/light/nrfconnect/zephyr/zephyr.hex"
