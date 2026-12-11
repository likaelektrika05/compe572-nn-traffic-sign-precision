function [score, mask, hidden] = nn_rgb_fixed(rgb, lut)
%NN_RGB_FIXED Hardware-accurate 3-3-1 RGB neural network.
% rgb may be an H-by-W-by-3 uint8 image or an N-by-3 RGB matrix.

if nargin < 2 || isempty(lut)
    lut = load_sigmoid_mif();
end

[pixels, imageSize] = unpack_rgb(rgb);
p = nn_rgb_parameters();

hidden = zeros(size(pixels, 1), 3, 'uint8');
for neuron = 1:3
    hidden(:, neuron) = nn_neuron_fixed( ...
        pixels, p.hiddenW(neuron, :), p.hiddenB(neuron), lut);
end

scoreVector = nn_neuron_fixed(hidden, p.outputW, p.outputB, lut);
maskVector = uint8(scoreVector >= 128) * uint8(255);

if isempty(imageSize)
    score = scoreVector;
    mask = maskVector;
else
    score = reshape(scoreVector, imageSize);
    mask = reshape(maskVector, imageSize);
    hidden = reshape(hidden, [imageSize, 3]);
end
end

function [pixels, imageSize] = unpack_rgb(rgb)
if ndims(rgb) == 3 && size(rgb, 3) == 3
    imageSize = [size(rgb, 1), size(rgb, 2)];
    pixels = reshape(uint8(rgb), [], 3);
elseif ismatrix(rgb) && size(rgb, 2) == 3
    imageSize = [];
    pixels = uint8(rgb);
else
    error('Input must be H-by-W-by-3 or N-by-3.');
end
end

