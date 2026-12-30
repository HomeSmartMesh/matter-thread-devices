# Sourced by the scripts of this folder. Runs a command in the shared Nordic SDK, see ../SDKS.md.
NCS=v3.4.0
ROOT="${SDK_ROOT:-$HOME/sdk}/nordic"
WS="$ROOT/ncs-matter-v1.0.1"
MATTER="$WS/modules/lib/matter"
export NRFUTIL_HOME="$ROOT/nrfutil/home"
export ZAP_INSTALL_PATH="$MATTER/.zap-install"
run() { "$ROOT/nrfutil/nrfutil" sdk-manager toolchain launch --ncs-version "$NCS" --chdir "$WS" -- "$@"; }
