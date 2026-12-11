function [score, mask, hidden] = nn_rgb_float(rgb)
%NN_RGB_FLOAT Readable floating-point model using quantized VHDL parameters.
% This model shows the neural-network math. Use nn_rgb_fixed for RTL truth.

if ndims(rgb) == 3 && size(rgb, 3) == 3
    imageSize = [size(rgb, 1), size(rgb, 2)];
    x = reshape(double(rgb), [], 3) / 255;
elseif ismatrix(rgb) && size(rgb, 2) == 3
    imageSize = [];
    x = double(rgb) / 255;
else
    error('Input must be H-by-W-by-3 or N-by-3.');
end

p = nn_rgb_parameters();
weightScale = 32;
biasScale = 32 * 256;

w1 = double(p.hiddenW) / weightScale;
b1 = double(p.hiddenB(:).') / biasScale;
w2 = double(p.outputW(:)) / weightScale;
b2 = double(p.outputB) / biasScale;

hidden = sigmoid_local(x * w1.' + b1);
scoreVector = sigmoid_local(hidden * w2 + b2);
maskVector = uint8(scoreVector >= 0.5) * uint8(255);

if isempty(imageSize)
    score = scoreVector;
    mask = maskVector;
else
    score = reshape(scoreVector, imageSize);
    mask = reshape(maskVector, imageSize);
    hidden = reshape(hidden, [imageSize, 3]);
end
end

function y = sigmoid_local(z)
y = 1 ./ (1 + exp(-z));
end

