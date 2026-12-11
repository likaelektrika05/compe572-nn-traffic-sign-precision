function stats = run_nn_rgb_demo(imageFilename)
%RUN_NN_RGB_DEMO Run float and bit-true models on an RGB image.

if nargin < 1
    imageFilename = 'test.png';
end

rgb = imread(imageFilename);
if size(rgb, 3) ~= 3
    error('The input must be an RGB image.');
end
rgb = uint8(rgb);

[scoreFloat, maskFloat] = nn_rgb_float(rgb);
[scoreFixed, maskFixed] = nn_rgb_fixed(rgb);
difference = uint8(maskFloat ~= maskFixed) * uint8(255);

imwrite(maskFloat, 'result_float.png');
imwrite(maskFixed, 'result_fixed.png');
imwrite(difference, 'result_difference.png');

stats.pixelCount = numel(maskFixed);
stats.fixedDetectedPixels = nnz(maskFixed);
stats.floatDetectedPixels = nnz(maskFloat);
stats.decisionAgreement = mean(maskFixed(:) == maskFloat(:));
stats.meanAbsoluteScoreError = mean(abs( ...
    double(scoreFixed(:)) / 255 - scoreFloat(:)));

fprintf('Pixels: %d\n', stats.pixelCount);
fprintf('Fixed-point detected pixels: %d\n', stats.fixedDetectedPixels);
fprintf('Float/fixed decision agreement: %.2f %%\n', ...
    100 * stats.decisionAgreement);
fprintf('Mean absolute score error: %.6f\n', ...
    stats.meanAbsoluteScoreError);

figure('Name', 'RGB Neural Network Results');
subplot(2, 2, 1); imshow(rgb); title('Input RGB');
subplot(2, 2, 2); imshow(scoreFloat, []); title('Float score');
subplot(2, 2, 3); imshow(maskFixed); title('Fixed/RTL mask');
subplot(2, 2, 4); imshow(difference); title('Decision mismatch');
end

