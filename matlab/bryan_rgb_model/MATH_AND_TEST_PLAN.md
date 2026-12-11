# What the project is doing

For every video pixel, the circuit receives three numbers: red, green, and
blue, each from 0 to 255. The network computes three hidden features and then
one final color score.

For hidden neuron `j`:

`z_j = w_jR*R + w_jG*G + w_jB*B + b_j`

`h_j = sigmoid(z_j)`

The output neuron is:

`z_out = v_1*h_1 + v_2*h_2 + v_3*h_3 + b_out`

`score = sigmoid(z_out)`

with `sigmoid(z) = 1/(1 + exp(-z))`. A score at least 0.5 is the target
traffic-sign color. In hardware, multiplication and addition are integer
operations and sigmoid is a ROM lookup rather than an exponential circuit.

# What you should implement

1. MATLAB floating-point model and training.
2. MATLAB fixed-point/bit-true golden model.
3. ASIC-compatible Verilog or SystemVerilog for multiplier, adder/accumulator,
   saturation/address conversion, sigmoid ROM, neuron, top network, and control
   pipeline.
4. A self-checking RTL testbench using vectors from MATLAB.
5. 45 nm synthesis and timing closure at 200 MHz (5 ns period).
6. Transistor-level schematics for the selected sub-blocks, simulation,
   floorplan, layout, DRC/LVS, extraction, and post-layout comparison as
   required by Projects 3 and 4.

# Recommended verification ladder

1. **Math test:** verify a few hand-calculated neuron sums.
2. **MATLAB fixed test:** run `test_nn_rgb_models`.
3. **Vector test:** generate at least 1,000 random RTL vectors.
4. **Module tests:** test multiplier, accumulator, clamp, ROM, and neuron alone.
5. **Network RTL test:** compare every output after the known pipeline latency.
6. **Image test:** process a PPM/image and compare the output mask pixel by
   pixel against MATLAB.
7. **Gate-level test:** rerun vectors on the synthesized netlist.
8. **Timing:** require nonnegative setup and hold slack at 200 MHz.
9. **Physical verification:** DRC and LVS at block and full-system level.
10. **Post-layout:** rerun the use case with extracted parasitics and compare
    delay, power, and functional output with schematic/RTL results.

# Important design warning

The GitHub design is FPGA VHDL and its sigmoid block is vendor memory IP. It
cannot simply be submitted as the final ASIC. Replace the vendor ROM with an
ASIC-synthesizable case/table or standard-cell ROM implementation, add enough
pipeline registers for 200 MHz, and delay valid/control signals by exactly the
same number of cycles as pixel data.

