# Neural network chip for traffic sign color detection

**Lia Surguladze** with Drake Lovelady, Bryan Heraz and Nikoloz Chkeidze · VLSI Circuit Design (COMPE 572) · San Diego State University · Fall 2026

Our team built a small neural network chip that looks at one pixel at a time and decides if it is a yellow traffic sign color. In Project 3 we built it in 16-bit fixed point. In Project 4 we made the numbers smaller, **16 → 8 → 4 bits**, and measured what that does to accuracy, chip area, power and timing in **45 nm CMOS at 200 MHz**.

![Output masks](images/mask_grid.png)
*White = the chip says "sign color". Rows are the same photo with less and more color. 16-bit and 8-bit look like MATLAB; 4-bit gets noisy first.*

## The network

A 3-3-1 network: 3 inputs (R, G, B) → 3 hidden neurons → 1 output neuron. Each neuron multiplies, adds a bias and goes through a sigmoid lookup table (ROM). The hardware is a pipeline: it takes one new pixel every clock and gives the answer 7 clocks later.

## Results

| | 16-bit | 8-bit | 4-bit |
|---|---|---|---|
| Match with MATLAB, test photo | 99.95% | 99.91% | 86.75% |
| Match with MATLAB, all 16.7M colors | 99.81% | 99.55% | 93.73% |
| Cell area after place and route (µm²) | 15,210 | 4,185 | 1,252 |
| Total power at 200 MHz (mW) | 0.837 | 0.227 | 0.0725 |
| Energy per pixel (pJ) | 4.18 | 1.14 | 0.36 |
| Max clock, estimated (MHz) | 257 | 303 | 532 |
| DRC / LVS / gate-level sim after layout | 0 / MATCH / PASS | 0 / MATCH / PASS | 0 / MATCH / PASS |

**8-bit is the best trade-off:** about 3.6× smaller and 3.7× less power than 16-bit, with almost the same accuracy. 4-bit is 12× smaller but marks a lot of grass as sign color.

![Accuracy vs bits](images/accuracy_vs_bits.png)
*Accuracy for every bit width from 4 to 16. It levels off around 8 bits.*

![Layouts](images/layouts.png)
*The three finished layouts, drawn to the same scale.*

## Who did what

| Part | Who |
|---|---|
| MATLAB model, training, reduced-precision neurons (`matlab/`, `rtl/`, `rtl_8bit/`, `rtl_4bit/`) | Drake Lovelady |
| Full network integration in Verilog (`bryan_neural_network_integration*/`, `matlab/bryan_rgb_model/`) | Bryan Heraz |
| Synthesis, place and route, DRC/LVS, post-layout simulation | Nikoloz Chkeidze |
| **Full-system verification and the bit-width comparison** (`lia_full_system_verification/`) | **Lia Surguladze** |

## My part: full-system verification

I checked the whole chip, not just single neurons.

1. **Bit-exact Python model.** MATLAB uses exact math, but the hardware rounds. So I wrote a model that rounds exactly like the RTL for any bit width. If the hardware is right, it has to match this model on every bit.
2. **Test photos.** Our sign photo at 5 color levels, from gray (0×) to twice as colorful (2×). 83,500 pixels each, 417,500 per version.
3. **Self-checking testbench.** Sends one pixel per clock at 200 MHz with random pauses, and checks every pixel's score, class, 7-clock latency and reset.
4. **Every possible color.** I also ran all 16,777,216 RGB colors through the models.

**Result:** all three RTL versions matched my model with **0 errors** on all 417,500 pixels. To make sure the testbench really catches bugs, I changed one weight by the smallest step on purpose, and it failed right away.

Run it: `lia_full_system_verification/p4/run_p4.sh <bits> <photo> <RTL files>` (Xcelium or Icarus Verilog).

## What I learned

Fewer bits saves a lot of area and power, but the accuracy loss is not even. 8 bits is almost free, while 4 bits breaks first on hard pixels like dry grass. And a testbench is only useful if you prove it can fail.

## Files

| Folder | What's inside |
|---|---|
| `docs/` | Project 4 presentation (PDF) |
| `matlab/` | training data, trained network, MATLAB models |
| `rtl/`, `rtl_8bit/`, `rtl_4bit/` | neuron and sigmoid ROM in 16, 8 and 4 bits, with testbenches |
| `bryan_neural_network_integration*/` | full network top module for each bit width |
| `lia_full_system_verification/` | bit-exact model, test photos, testbenches, results |
