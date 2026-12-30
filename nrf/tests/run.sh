#!/usr/bin/env bash
# Tests the button logic on the computer, without a dongle. Needs a C++ compiler, or the one of the Nordic SDK's west environment.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"${CXX:-g++}" -std=c++17 -Wall -Wextra -Werror gestures_test.cpp -o "$out/gestures_test"
"$out/gestures_test"
