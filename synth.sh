#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
"${YOSYS:-yosys}" -l build/synth_all.log scripts/synth_all.ys
