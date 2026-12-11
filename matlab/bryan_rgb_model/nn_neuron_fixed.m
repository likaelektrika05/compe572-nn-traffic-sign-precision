function y = nn_neuron_fixed(x, weights, bias, lut)
%NN_NEURON_FIXED Bit-true model of one VHDL neuron.
% x is N-by-3 and contains integer values from 0 to 255.

if size(x, 2) ~= 3
    error('x must be an N-by-3 RGB/activation matrix.');
end

% Double arithmetic is exact here because all integer results are far below
% the 53-bit exact-integer limit of IEEE double precision.
acc = double(x) * double(weights(:)) + double(bias);
acc = min(max(acc, -32768), 32767);

% VHDL: sumAddress <= sum + 32768, then ROM gets bits 15 downto 2.
address = floor((acc + 32768) / 4);
y = lut(address + 1);
end

