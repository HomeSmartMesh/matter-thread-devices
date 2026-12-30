#!/usr/bin/env bash
# Installs the nRF Connect SDK with the Matter add-on for Linux or WSL. Needs git and curl, no root.
# Safe to run again: it continues where it stopped.
set -euo pipefail
NCS=v3.4.0       # selected by the add-on
ADDON=v1.0.1
ROOT="${SDK_ROOT:-$HOME/sdk}/nordic"
export NRFUTIL_HOME="$ROOT/nrfutil/home"
NRFUTIL="$ROOT/nrfutil/nrfutil"

mkdir -p "$NRFUTIL_HOME"
if [ ! -x "$NRFUTIL" ]; then
  curl -sSfL -o "$NRFUTIL" https://files.nordicsemi.com/artifactory/swtools/external/nrfutil/executables/x86_64-unknown-linux-gnu/nrfutil
  chmod +x "$NRFUTIL"
fi
"$NRFUTIL" install sdk-manager
"$NRFUTIL" sdk-manager config install-dir set "$ROOT"
"$NRFUTIL" sdk-manager toolchain install --ncs-version "$NCS"
rm -rf "$ROOT/downloads" "$ROOT/tmp"

WS="$ROOT/ncs-matter-$ADDON"
mkdir -p "$WS" && cd "$WS"
[ -d ncs-matter/.git ] || git clone -q --depth 1 -b "$ADDON" -c advice.detachedHead=false https://github.com/nrfconnect/ncs-matter.git ncs-matter
run() { "$NRFUTIL" sdk-manager toolchain launch --ncs-version "$NCS" --chdir "$WS" -- "$@"; }
[ -d .west ] || run west init -l ncs-matter
run west update --narrow -o=--depth=1
run west zap-install -m "$WS/modules/lib/matter"  # code generator that Matter applications need, goes into modules/lib/matter/.zap-install
echo "{\"nRF Connect SDK\": \"$NCS\", \"Matter add-on\": \"$ADDON\"}" > "$ROOT/sdk.json"  # read by the inventory in electro-context
echo "Nordic SDK ready in $ROOT"
