function test_nn_rgb_models()
%TEST_NN_RGB_MODELS Basic consistency and regression tests.

lut = load_sigmoid_mif();
assert(numel(lut) == 16384);
assert(lut(1) == 2);
assert(lut(4096 + 1) == 30);
assert(lut(8192 + 1) == 127);
assert(lut(16384) == 253);

rgb = uint8([ ...
      0,   0,   0; 255, 255, 255; 255,   0,   0; ...
      0, 255,   0;   0,   0, 255; 255, 255,   0; ...
      0, 255, 255; 255,   0, 255; 128, 128, 128]);

[fixedScore, fixedMask, hidden] = nn_rgb_fixed(rgb, lut);
[floatScore, floatMask] = nn_rgb_float(rgb);

assert(isequal(size(fixedScore), [size(rgb, 1), 1]));
assert(isequal(size(hidden), [size(rgb, 1), 3]));
assert(all(double(fixedScore) >= 0 & double(fixedScore) <= 255));
assert(all(fixedMask == 0 | fixedMask == 255));
assert(all(floatScore >= 0 & floatScore <= 1));
assert(all(floatMask == 0 | floatMask == 255));

fprintf('Directed RGB test results:\n');
fprintf(' R   G   B   FixedScore   FixedClass   FloatScore\n');
fprintf('%3d %3d %3d      %3d           %d         %.4f\n', ...
    [double(rgb), double(fixedScore), double(fixedMask >= 128), floatScore].');
fprintf('All MATLAB model tests passed.\n');
end

