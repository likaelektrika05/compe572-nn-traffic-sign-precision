# RGB Neural Network MATLAB Reference Model

This folder contains a clean MATLAB model of the `NN_RGB_FPGA` color detector.
It is organized in three levels:

1. `nn_rgb_float.m` - easy-to-read mathematical reference model.
2. `nn_rgb_fixed.m` - bit-true model of the supplied VHDL datapath.
3. `train_rgb_network.m` - optional training code for creating new weights.

The supplied network has three RGB inputs, three hidden neurons, and one
output neuron. A score of 0.5 or greater means "target color."

## Quick start

Place a test image in this directory as `test.png`, then run:

```matlab
run_nn_rgb_demo('test.png');
```

The script creates:

- `result_float.png` - floating-point classification mask
- `result_fixed.png` - hardware-accurate classification mask
- `result_difference.png` - pixels where the two decisions differ

Run the self-test with:

```matlab
test_nn_rgb_models
```

Create an RTL test-vector CSV with:

```matlab
generate_test_vectors('rtl_vectors.csv', 1000);
```

Each CSV row contains `R,G,B,EXPECTED_SCORE,EXPECTED_CLASS`. The expected
score is the exact 8-bit value expected from the VHDL network.

## Training your own detector

Prepare two images of exactly the same size:

- `training.png`: ordinary RGB image.
- `labels_color.png`: white where the desired traffic-sign color appears and
  black elsewhere.

Then run:

```matlab
model = train_rgb_network('training.png', 'labels_color.png', ...
    'Epochs', 400, 'LearningRate', 0.5, 'SampleLimit', 100000);

fixed = quantize_nn_params(model);
disp(fixed);
```

Training is deliberately written without Deep Learning Toolbox so that the
math is visible. For a large 1280x720 image, sampling 50,000 to 100,000 pixels
is much faster than using every pixel and is normally sufficient for an
initial experiment.

## Fixed-point conventions

- RGB and neuron outputs: unsigned 8-bit integers, 0 to 255.
- Weights: trained floating-point weights multiplied by 32 and truncated.
- Biases: trained bias multiplied by `32*256 = 8192` and truncated.
- Accumulator: clamped to -32768 through +32767.
- ROM address: `floor((sum + 32768)/4)`, giving 14 address bits.
- ROM result: unsigned 8-bit sigmoid value.

The exact lookup values from `sigmoid_14_bit.mif` are included so the fixed
model does not approximate the FPGA result.

