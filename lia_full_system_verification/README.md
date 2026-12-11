# Full System Verification — Lia Surguladze

COMPE 572 Project 7: Neural Network for Traffic Sign Color Detection.

This folder checks the complete RTL (`bryan_neural_network_integration/rtl/neural_network.v` + `rtl/neuron.v` + `rtl/sigmoid_rom.v`) against the MATLAB model (`matlab/trained_image_nn.mat`). The RTL is not changed.

## How the check works

1. **Golden model** (`python/golden_model.py`) has two models:
   - **MATLAB float model**: the same math as `matlab/test_new_image.m`, using the exact trained weights.
   - **Bit-exact model**: the same fixed-point math as the RTL (Q2.14 inputs, Q5.11 weights, 256-entry sigmoid ROM). It reproduces all 16 scores in Bryan's `neural_network_tb.v`.
2. **Self-checking testbench** (`rtl/neural_network_full_tb.v`) reads `vectors.hex`, sends pixels back-to-back at 200 MHz with random idle cycles (20%), and checks **every** output for:
   - exact score (all 16 bits)
   - class (white/black)
   - latency of exactly 7 clock cycles
   - correct order, with no missing or extra outputs
   - Phase 2 asserts reset in the middle of a burst. It checks that the outputs clear, that no stale results come out afterwards, and that the pipeline works again.

## Results

| Test | Pixels | Result |
|---|---|---|
| Random + corner cases + R/G/B/gray ramps | 60,000 | **PASS**, 0 errors |
| Full test photo `test_sign.jpg` (250×334) | 83,500 | **PASS**, 0 errors |
| Mid-stream reset | – | **PASS** |
| Latency | – | 7 cycles = 35 ns at 200 MHz |
| Throughput | – | 1 pixel per clock = 200 Mpixel/s |

**RTL vs MATLAB (float) classification**

| Data set | Agreement | Pixels that differ |
|---|---|---|
| Test photo | **99.95%** | 40 of 83,500 |
| Random 60k set | 99.81% | 114 of 60,000 |
| **Every possible color** (2^24 = 16,777,216, model only) | **99.81%** | 32,617 |

All differences are pixels whose score is very close to the 0.5 threshold. They come from rounding the weights to Q5.11 and from the sigmoid ROM step size (1/16). They are not logic bugs. The largest score error is 0.062.

**Does the testbench catch bugs?** Yes. Changing one bias by 1 LSB gave 219 score errors, and changing `>=` to `>` in the classifier gave 85 errors. Both runs were flagged as FAILED.

Images: `results/test_sign_original_matlab_rtl.png` (original | MATLAB | RTL), `results/test_sign_rtl_simulation.png` (actual RTL simulation output), `results/test_sign_diff_red.png` (the differing pixels shown in red).

Note: the photo pixels were decoded with a browser JPEG decoder. MATLAB's `imread` may differ by ±1 on a few pixels. The RTL and MATLAB columns above were computed from the same decoded pixels.

## Notes for synthesis

1. **The divide by 255 in `rgb_to_q14` can be removed.** `(rgb*16384+127)/255` equals `(rgb<<6) + ((rgb+2)>>2)` for all 256 inputs (checked exhaustively). This turns a divider into one adder per channel. A ready version is in `rtl_suggested/neural_network_nodiv.v`, and it also passes all 60,000 vectors. It is optional: the tool may also optimize a divide by a constant, but this version is guaranteed small and fast.
2. All weights are constants, so synthesis turns the 12 multipliers into shift-and-add logic. This is smaller than general multipliers.
3. There are 4 copies of the sigmoid ROM (one per neuron), each 256 × 15 bits of combinational logic.
4. Verilator lint shows only width-extension warnings (intended sign extension and truncation). No latches, no multiple drivers.

## How to run

From the repo root:

```bash
# School server (Xcelium)
bash lia_full_system_verification/run_xcelium.sh random_60k
bash lia_full_system_verification/run_xcelium.sh test_sign

# Icarus Verilog
bash lia_full_system_verification/run_iverilog.sh random_60k

# Regenerate vectors / exhaustive sweep (needs numpy, pillow)
python3 lia_full_system_verification/python/golden_model.py sweep
python3 lia_full_system_verification/python/golden_model.py vectors 60000 572 lia_full_system_verification/vectors/random_60k.hex
python3 lia_full_system_verification/python/golden_model.py image matlab/images/test_sign.jpg lia_full_system_verification/vectors/test_sign.hex
```
