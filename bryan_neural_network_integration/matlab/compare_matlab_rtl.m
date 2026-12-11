% Compare actual Xcelium output with the trained MATLAB model.

here = fileparts(mfilename('fullpath'));
repo = fullfile(here, '..', '..');
myFolder = fullfile(repo, 'bryan_neural_network_integration');

% Read the PASS lines printed by the RTL simulation.
logText = fileread(fullfile(myFolder, 'rtl_simulation.log'));
tokens = regexp(logText, ...
    'PASS pixel (\d+): score=(\d+) class=([01])', 'tokens');
assert(numel(tokens) == 16, 'Expected 16 RTL pixel results');

rtlScore = zeros(16, 1);
rtlClass = zeros(16, 1);
for i = 1:16
    assert(str2double(tokens{i}{1}) == i-1, ...
        'RTL pixel order is incorrect');
    rtlScore(i) = str2double(tokens{i}{2});
    rtlClass(i) = str2double(tokens{i}{3});
end

% Same 16 RGB pixels sent by neural_network_tb.v.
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

% Run the team's trained MATLAB model.
model = load(fullfile(repo, 'matlab', 'trained_image_nn.mat'));
X = double(rgb)' / 255;
hidden = 1 ./ (1 + exp(-(model.W1 * X + model.b1)));
matlabScore = (1 ./ (1 + exp( ...
    -(model.W2 * hidden + model.b2))))';
matlabClass = double(matlabScore >= 0.5);

matches = sum(matlabClass == rtlClass);

% Write a report that you can include with your contribution.
reportPath = fullfile(myFolder, 'VERIFICATION_RESULTS.txt');
fid = fopen(reportPath, 'w');
assert(fid ~= -1, 'Could not create verification report');

fprintf(fid, 'MATLAB versus RTL: %d of 16 classifications match\n\n', ...
    matches);
fprintf(fid, 'Pixel  R   G   B   MATLAB_score  RTL_score_Q14  MATLAB_class  RTL_class\n');

for i = 1:16
    fprintf(fid, '%5d %3d %3d %3d %14.6f %14d %13d %10d\n', ...
        i-1, rgb(i,1), rgb(i,2), rgb(i,3), ...
        matlabScore(i), rtlScore(i), matlabClass(i), rtlClass(i));
end

fclose(fid);

fprintf('MATLAB versus RTL: %d of 16 classifications match\n', matches);
fprintf('Report saved: %s\n', reportPath);
assert(matches == 16, 'MATLAB and RTL classifications differ');
disp('PASS: MATLAB and RTL agree on all 16 tested pixels');
