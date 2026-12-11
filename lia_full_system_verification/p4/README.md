# Project 4: Fewer Bits and Saturation Tests

Goal: make the chip cheaper by using fewer bits (16 → 8 → 4), and show how much accuracy we lose. We also test photos with less and more color (saturation).

## Number format for each bit width

All stored numbers use B bits. With B = 16 this is exactly the current RTL.

| | 16-bit (now) | 8-bit | 4-bit |
|---|---|---|---|
| Input / hidden values (1.0 =) | 16384 (Q2.14) | 64 (Q2.6) | 4 (Q2.2) |
| Input conversion | `(rgb*16384+127)/255` | `(rgb+2)>>2` | `(rgb+32)>>6` |
| Weight fraction bits | 11 | 3 | -1 (stored value × 2) |
| Neuron sum | `x0*w0+x1*w1+x2*w2 + (bias<<14)` | `... + (bias<<6)` | `... + (bias<<2)` |
| ROM address | `z>>>21`, 256 entries | `z>>>5`, 256 entries | `z<<<3`, 256 entries |
| Class = 1 when score ≥ | 8192 | 32 | 2 |

- ROM address is clamped to the table (same as now). Every version uses a 256-entry ROM covering z from -8 to +8, like the team RTL (`rtl_8bit`, `rtl_4bit`).
- 8-bit weights: W1 = [[-35,-32,68],[-23,-18,32],[21,17,-39]], b1 = [10,9,-5], W2 = [-91,-42,56], b2 = 26
- 4-bit weights: W1 = [[-2,-2,4],[-1,-1,2],[1,1,-2]], b1 = [1,1,0], W2 = [-6,-3,4], b2 = 2
- The 8-bit and 4-bit input conversions above give the same result as `(rgb*2^FI+127)/255` for all 256 inputs.

This is the format the team RTL uses. If the RTL changes, the model (`python/model_bits.py`) needs to be updated to match it.

## Results

**Every possible color (16,777,216):**

| Bits | Match with MATLAB |
|---|---|
| 16 | 99.81% |
| 8 | 99.55% |
| 4 | 93.73% |

**Test photo at each saturation** (0 = gray, 1 = normal, 2 = twice as colorful):

| Saturation | 16-bit | 8-bit | 4-bit |
|---|---|---|---|
| 0.0 | 100.00% | 100.00% | 100.00% |
| 0.5 | 99.86% | 99.69% | 90.58% |
| 1.0 | 99.95% | 99.91% | 86.75% |
| 1.5 | 99.25% | 98.76% | 82.17% |
| 2.0 | 99.67% | 99.20% | 93.17% |

(Match with MATLAB run on that same photo. Full table: `results/accuracy_table.md`.)

What this shows:
- **8 bits is almost as good as 16 bits**, so it is a cheap win.
- **4 bits still finds the sign, but marks a lot of the grass white** (about 30% white pixels instead of 18% on the normal photo). It is the first version to break.
- **Gray photo:** nothing is detected by any version, because there is no yellow.
- **Too much color (1.5–2.0):** the grass looks yellow, so even MATLAB marks it white. This is a limit of the network itself, not of the bit width.

Pictures: `results/mask_grid.png` (all versions on all photos) and `results/accuracy_vs_bits.png` (accuracy for 4 to 16 bits). On the graph, the photo line jumps around at 4–5 bits because one photo is a small sample. The random-colors line is the better overall measure. The 5, 6 and 7-bit points use a smaller ROM (2^B entries).

## Testing the new RTL

One command per version, from the repo root:

```bash
bash lia_full_system_verification/p4/run_p4.sh 8 100 <8-bit RTL files>
bash lia_full_system_verification/p4/run_p4.sh 4 100 <4-bit RTL files>
```

- The second number is the photo: 000, 050, 100, 150 or 200 (saturation × 100).
- Add `SIM=iverilog` in front to use Icarus Verilog instead of Xcelium.
- The top module must be `neural_network` with the same ports as before. `score_out` is B bits wide.
- The testbench (`rtl/neural_network_p4_tb.v`) checks every pixel: exact score, class, 7-cycle latency, no missing or extra outputs, and reset in the middle of a run.
- Example with the team RTL: `bash lia_full_system_verification/p4/run_p4.sh 8 100 bryan_neural_network_integration_8bit/rtl/neural_network.v rtl_8bit/neuron.v rtl_8bit/sigmoid_rom.v`

## RTL test results

The team RTL was tested on all 5 photos (83,500 pixels each): 16-bit, 8-bit (`rtl_8bit` + `bryan_neural_network_integration_8bit`) and 4-bit (`rtl_4bit` + `bryan_neural_network_integration_4bit`).

| Version | Photos | Pixels | Result |
|---|---|---|---|
| 16-bit | 5 | 417,500 | PASS, bit-exact |
| 8-bit | 5 | 417,500 | PASS, bit-exact |
| 4-bit | 5 | 417,500 | PASS, bit-exact |

Every score, class, 7-cycle latency and reset check matched the model.

## Files

- `images/` saturation versions of the test photo
- `matlab/make_saturated_images.m` makes the same photos in MATLAB
- `python/saturate.py` makes the photos in Python
- `python/model_bits.py` bit-exact model for any bit width, test vectors, ROM tables (`rom` command)
- `python/compare_bits.py` makes all tables and pictures in `results/` (run from the p4 folder with `PYTHONPATH=python:../python`)
- `rtl/neural_network_p4_tb.v` testbench, `run_p4.sh` run script
