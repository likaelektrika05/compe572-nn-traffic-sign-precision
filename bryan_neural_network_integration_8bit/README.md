# 8-Bit Neural Network Integration

This folder contains my 8-bit integration of the team's 3-3-1 RGB neural network. Three hidden neurons process each RGB pixel in parallel, and their outputs feed a fourth neuron. The network produces an 8-bit Q2.6 score and a class result.

#Files

rtl/neural_network.v connects the four neurons and converts RGB inputs to Q2.6.

rtl/neural_network_tb.v tests 16 consecutive pixels, checking the score, class, and output timing.

matlab/compare_matlab_rtl_8bit.m compares simulation results with an 8-bit fixed-point calculation and the original MATLAB model.

rtl_simulation.log contains the saved Xcelium test output.

VERIFICATION_RESULTS_8bit.txt contains the MATLAB comparison table and summary.

This version uses the team's rtl_8bit/neuron.v and rtl_8bit/sigmoid_rom.v. These files use a 256-entry sigmoid table and are not copied into this folder.

Run the RTL test

From the repository root, run:

xrun -64bit -sv -top neural_network_tb bryan_neural_network_integration_8bit/rtl/neural_network_tb.v bryan_neural_network_integration_8bit/rtl/neural_network.v rtl_8bit/neuron.v rtl_8bit/sigmoid_rom.v | tee bryan_neural_network_integration_8bit/rtl_simulation.log

A successful test ends with: PASS: 16 consecutive 8-bit network tests

Compare with MATLAB

From the repository root, run:

matlab -batch "addpath('bryan_neural_network_integration_8bit/matlab'); compare_matlab_rtl_8bit"

This prints a table of all 16 pixels and saves VERIFICATION_RESULTS_8bit.txt. The fixed-point check compares exact scores. The original floating-point MATLAB comparison checks classifications.
