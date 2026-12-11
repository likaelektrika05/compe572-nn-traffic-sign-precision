# 4-Bit Neural Network Integration

This folder contains my 4-bit integration of the team's 3-3-1 RGB neural network. Three hidden neurons process each RGB pixel in parallel, and their outputs feed a fourth neuron. The network produces a 4-bit Q2.2 score and a class result.

Files

rtl/neural_network.v connects the four neurons and converts RGB inputs to Q2.2.

rtl/neural_network_tb.v tests 16 consecutive pixels, checking the score, class, and output timing.

matlab/compare_matlab_rtl_4bit.m compares the simulation results with a 4-bit fixed-point calculation and the original MATLAB model.

rtl_simulation.log contains the saved Xcelium test output.

VERIFICATION_RESULTS_4bit.txt contains the MATLAB comparison table and summary.

This version uses Drake's rtl_4bit/neuron.v and rtl_4bit/sigmoid_rom.v. These files use a 256-entry sigmoid table and are not copied into this folder.

Run the RTL test

From the repository root, run:

xrun -64bit -sv -top neural_network_tb bryan_neural_network_integration_4bit/rtl/neural_network_tb.v bryan_neural_network_integration_4bit/rtl/neural_network.v rtl_4bit/neuron.v rtl_4bit/sigmoid_rom.v | tee bryan_neural_network_integration_4bit/rtl_simulation.log

A successful test ends with: PASS: 16 consecutive 4-bit network tests

Compare with MATLAB

From the repository root, run:

matlab -batch "addpath('bryan_neural_network_integration_4bit/matlab'); compare_matlab_rtl_4bit"

This prints a table of all 16 pixels and saves VERIFICATION_RESULTS_4bit.txt. All 16 RTL scores matched the fixed-point MATLAB calculation, and all 16 classes matched the original trained MATLAB model for these test pixels.
