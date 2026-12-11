function vectors = generate_test_vectors(filename, randomCount)
%GENERATE_TEST_VECTORS Produce self-checking RTL stimulus/expected data.

if nargin < 1, filename = 'rtl_vectors.csv'; end
if nargin < 2, randomCount = 1000; end

directed = uint8([ ...
      0,   0,   0; 255, 255, 255; 255,   0,   0; ...
      0, 255,   0;   0,   0, 255; 255, 255,   0; ...
      0, 255, 255; 255,   0, 255; 128, 128, 128]);
rng(572, 'twister');
random = uint8(randi([0, 255], randomCount, 3));
rgb = [directed; random];
[score, mask] = nn_rgb_fixed(rgb);

vectors = [double(rgb), double(score), double(mask >= 128)];
fid = fopen(filename, 'w');
if fid < 0, error('Could not open %s for writing.', filename); end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, 'R,G,B,EXPECTED_SCORE,EXPECTED_CLASS\n');
fprintf(fid, '%d,%d,%d,%d,%d\n', vectors.');
fprintf('Wrote %d test vectors to %s.\n', size(vectors, 1), filename);
end

