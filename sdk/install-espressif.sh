#!/usr/bin/env bash
# Installs ESP-IDF for Linux or WSL. Needs git, curl and uv, no root.
# Safe to run again: it continues where it stopped.
set -euo pipefail
IDF=v5.5.7
PY=3.12
ROOT="${SDK_ROOT:-$HOME/sdk}/espressif"
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"
export IDF_TOOLS_PATH="$ROOT/tools"
export IDF_PATH="$ROOT/esp-idf-$IDF"

mkdir -p "$ROOT"
[ -d "$IDF_PATH/.git" ] || git clone -q --depth 1 --shallow-submodules --recurse-submodules -j 8 -b "$IDF" -c advice.detachedHead=false https://github.com/espressif/esp-idf.git "$IDF_PATH"
# Ubuntu's Python has no venv module without an extra package, the one from uv has.
export UV_PYTHON_INSTALL_DIR="$ROOT/python"
uv python install "$PY"
PATH="$(dirname "$(uv python find --managed-python "$PY")"):$PATH"
"$IDF_PATH/install.sh" all
python3 "$IDF_PATH/tools/idf_tools.py" install cmake ninja
rm -rf "$IDF_TOOLS_PATH/dist"

cat > "$ROOT/activate.sh" <<A
# source this file before using idf.py
export IDF_TOOLS_PATH="$IDF_TOOLS_PATH"
export PATH="$(dirname "$(uv python find --managed-python "$PY")"):\$PATH"
. "$IDF_PATH/export.sh"
A
echo "{\"ESP-IDF\": \"$IDF\"}" > "$ROOT/sdk.json"  # read by the inventory in electro-context
echo "ESP-IDF ready in $ROOT"
