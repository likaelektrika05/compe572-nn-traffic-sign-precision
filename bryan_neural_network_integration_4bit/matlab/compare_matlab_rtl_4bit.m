function compare_matlab_rtl_4bit()
% Compare the 4-bit RTL simulation with MATLAB.

here = fileparts(mfilename('fullpath'));
repo = fullfile(here, '..', '..');

% Read the 16 results from the Xcelium log.
logText = fileread(fullfile(here, '..', 'rtl_simulation.log'));
tokens = regexp(logText, ...
    'PASS pixel (\d+): score=(\d+) class=([01])', 'tokens');
assert(numel(tokens) == 16, 'Expected 16 PASS pixel lines');

rtlScore = zeros(16, 1);
rtlClass = zeros(16, 1);
for i = 1:16
    assert(str2double(tokens{i}{1}) == i-1, ...
        'Pixels in the log are out of order');
    rtlScore(i) = str2double(tokens{i}{2});
    rtlClass(i) = str2double(tokens{i}{3});
end

% The same pixels used in neural_network_tb.v.
rgb = [  0   0   0;
       255 255 255;
       255   0   0;
         0 255   0;
         0   0 255;
       255 255   0;
         0 255 255;
       255   0 255;
       128 128 128;
       120   0   0;
       119   0   0;
       180  60  40;
       180 160  20;
        40 120  40;
        90  90  90;
       254 100  40];

% Read Drake's 256-entry sigmoid ROM.
romText = fileread(fullfile(repo, 'rtl_4bit', 'sigmoid_rom.v'));
entries = regexp(romText, ...
    '8''d(\d+):\s*sigmoid_out\s*=\s*4''d(\d+);', 'tokens');
assert(numel(entries) == 256, 'Expected 256 sigmoid entries');

rom = nan(256, 1);
for i = 1:256
    address = str2double(entries{i}{1});
    rom(address + 1) = str2double(entries{i}{2});
end
assert(all(~isnan(rom)), 'Sigmoid table has missing entries');

% Quantize the trained weights to the 4-bit values.
model = load(fullfile(repo, 'matlab', 'trained_image_nn.mat'));
W1 = round(model.W1 / 2);
b1 = round(model.b1 / 2);
W2 = round(model.W2 / 2);
b2 = round(model.b2 / 2);

assert(isequal(W1, [-2 -2 4; -1 -1 2; 1 1 -2]));
assert(isequal(b1(:), [1; 1; 0]));
assert(isequal(W2, [-6 -3 4]));
assert(isequal(b2, 2));

% Repeat the 4-bit RTL's input conversion and neuron calculations.
fixedScore = zeros(16, 1);
for p = 1:16
    x = floor((rgb(p, :)' + 32) / 64);
    h = zeros(3, 1);

    for n = 1:3
        z = sum(W1(n, :)' .* x) + b1(n) * 4;
        index = z * 8;  % Same as z_extended <<< 3
        address = max(0, min(255, index + 128));
        h(n) = rom(address + 1);
    end

    z = sum(W2(:) .* h) + b2 * 4;
    index = z * 8;
    address = max(0, min(255, index + 128));
    fixedScore(p) = rom(address + 1);
end

fixedClass = double(fixedScore >= 2);
assert(isequal(rtlScore, fixedScore), ...
    'RTL scores differ from the fixed-point MATLAB calculation');
assert(isequal(rtlClass, fixedClass), ...
    'RTL classes differ from the fixed-point MATLAB calculation');

% Run the original floating-point MATLAB model.
X = double(rgb)' / 255;
hidden = 1 ./ (1 + exp(-(model.W1 * X + model.b1)));
matlabScore = (1 ./ (1 + exp( ...
    -(model.W2 * hidden + model.b2))))';
matlabClass = double(matlabScore >= 0.5);
classMatches = sum(rtlClass == matlabClass);

% Display all 16 results in the MATLAB terminal.
results = table(rgb(:,1), rgb(:,2), rgb(:,3), ...
    matlabScore, fixedScore, rtlScore, matlabClass, rtlClass, ...
    'VariableNames', {'R', 'G', 'B', 'MATLAB_Score', ...
    'Fixed_Score_Q2_2', 'RTL_Score_Q2_2', ...
    'MATLAB_Class', 'RTL_Class'});
disp(results);

% Save the comparison to a text report.
report = fullfile(here, '..', 'VERIFICATION_RESULTS_4bit.txt');
fid = fopen(report, 'w');
assert(fid ~= -1, 'Could not create the report');

fprintf(fid, '4-bit RTL vs fixed-point MATLAB: 16/16 exact scores and classes\n');
fprintf(fid, '4-bit RTL vs original MATLAB: %d/16 classes match\n\n', ...
    classMatches);
fprintf(fid, ...
    'Pixel R G B MATLAB_score RTL_score_Q2_2 MATLAB_class RTL_class\n');

for p = 1:16
    fprintf(fid, '%d %d %d %d %.6f %d %d %d\n', ...
        p-1, rgb(p,1), rgb(p,2), rgb(p,3), ...
        matlabScore(p), rtlScore(p), matlabClass(p), rtlClass(p));
end
fclose(fid);

fprintf('PASS: 16/16 exact fixed-point scores and classes match RTL\n');
fprintf('Original MATLAB classes matched: %d/16\n', classMatches);
fprintf('Report saved: %s\n', report);
end
