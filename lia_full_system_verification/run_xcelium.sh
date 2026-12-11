#!/bin/bash
# Run full-system verification on the school server (Cadence Xcelium).
# Usage (from repo root):  bash lia_full_system_verification/run_xcelium.sh [random_60k|test_sign]
set -e
SET=${1:-random_60k}
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
mkdir -p "$HERE/run_$SET" && cd "$HERE/run_$SET"
cp "$HERE/vectors/$SET.hex" vectors.hex
xrun -64bit -access +rwc -defparam neural_network_full_tb.N_MAX=90000 \
     "$HERE/rtl/neural_network_full_tb.v" \
     "$REPO/bryan_neural_network_integration/rtl/neural_network.v" \
     "$REPO/rtl/neuron.v" "$REPO/rtl/sigmoid_rom.v" | tee sim.log
