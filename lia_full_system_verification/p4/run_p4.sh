#!/bin/bash
# Test one bit-width version of the RTL on one photo.
#
# Usage (from the repo root):
#   bash lia_full_system_verification/p4/run_p4.sh BITS SATURATION RTL_FILES...
# Examples:
#   bash lia_full_system_verification/p4/run_p4.sh 8 100 rtl_8bit/*.v
#   bash lia_full_system_verification/p4/run_p4.sh 4 050 rtl_4bit/*.v
#   SIM=iverilog bash lia_full_system_verification/p4/run_p4.sh 16 100 \
#       bryan_neural_network_integration/rtl/neural_network.v rtl/neuron.v rtl/sigmoid_rom.v
#
# SATURATION is 000, 050, 100, 150 or 200 (photos in p4/images).
# The top module must be called neural_network with the same ports as before.
# ROM_BITS = sigmoid ROM address bits (default 8, 256 entries, same as the team's RTL).
# Needs python3 with numpy and pillow to make the test vectors.
set -e
BITS=$1; SAT=$2; shift 2
HERE=$(cd "$(dirname "$0")" && pwd)
RUN="$HERE/runs/${BITS}bit_sat${SAT}"
mkdir -p "$RUN"
RTL=(); for f in "$@"; do RTL+=("$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"); done
python3 "$HERE/python/model_bits.py" vectors "$BITS" "$HERE/images/test_sign_sat${SAT}.png" "$RUN/vectors.hex" "${ROM_BITS:-8}"
cd "$RUN"
if [ "${SIM:-xcelium}" = "iverilog" ]; then
    iverilog -g2005 -P neural_network_p4_tb.W="$BITS" -o tb "$HERE/rtl/neural_network_p4_tb.v" "${RTL[@]}"
    vvp -n tb | tee sim.log
else
    xrun -64bit -access +rwc -defparam neural_network_p4_tb.W="$BITS" \
         "$HERE/rtl/neural_network_p4_tb.v" "${RTL[@]}" | tee sim.log
fi
