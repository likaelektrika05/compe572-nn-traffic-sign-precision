% Make versions of the test photo with less or more color (saturation).
% factor 0 = gray, 1 = original, 2 = twice as colorful (capped at full color)
% Same math as p4/python/saturate.py. Run from the repo root.

img = imread('matlab/images/test_sign.jpg');
factors = [0 0.5 1 1.5 2];
outDir = 'lia_full_system_verification/p4/images';
if ~exist(outDir, 'dir'), mkdir(outDir); end

for f = factors
    hsv = rgb2hsv(img);
    hsv(:, :, 2) = min(hsv(:, :, 2) * f, 1);
    out = im2uint8(hsv2rgb(hsv));
    name = fullfile(outDir, sprintf('test_sign_sat%03d.png', round(f * 100)));
    imwrite(out, name);
    fprintf('wrote %s\n', name);
end
