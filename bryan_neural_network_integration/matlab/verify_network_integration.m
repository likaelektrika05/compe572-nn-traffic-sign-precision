function verify_network_integration()
% Check the RTL testbench scores using the team's model

% Find the team repository from this file's location.
here = fileparts(mfilename('fullpath'));
repo = fullfile(here, '..', '..');

% Read your friend's trained model and RTL sigmoid table.
model = load(fullfile(repo, 'matlab', 'trained_image_nn.mat'));
romText = fileread(fullfile(repo, 'rtl', 'sigmoid_rom.v'));

matches = regexp(romText, ...
    '8''d(\d+):\s*sigmoid_out\s*=\s*16''d(\d+);', 'tokens');
assert(numel(matches) == 256, ...
    'Expected 256 entries in the sigmoid ROM');

rom = zeros(256, 1);
for i = 1:256
    addr = str2double(matches{i}{1});
    rom(addr + 1) = str2double(matches{i}{2});
end

% Convert trained weights and biases to the RTL number format.
W1 = round(model.W1 * 2048);
b1 = round(model.b1 * 2048);
W2 = round(model.W2 * 2048);
b2 = round(model.b2 * 2048);

% Check that these numbers match neural_network.v.
assert(isequal(W1, [-9067 -8284 17507; ...
                    -5874 -4485 8179; ...
                     5338  4377 -9975]));
assert(isequal(b1(:), [2601; 2225; -1251]));
assert(isequal(W2, [-23264 -10802 14401]));
assert(isequal(b2, 6758));

% The same RGB pixels used in neural_network_tb.v.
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

% Scores expected by neural_network_tb.v.
expected = [15; 38; 16378; 16370; 5; 16378; 5; 5; ...
            25; 14731; 14431; 16234; 16378; 2426; 20; 16378];

scores = zeros(size(rgb, 1), 1);

for p = 1:size(rgb, 1)
    % Convert the RGB pixel to the RTL input format.
    x = floor((rgb(p, :)' * 16384 + 127) / 255);

    % Calculate the three hidden-neuron outputs.
    h = zeros(3, 1);
    for n = 1:3
        z = sum(W1(n, :)' .* x) + b1(n) * 16384;
        index = floor(z / 2^21);
        addr = max(0, min(255, index + 128));
        h(n) = rom(addr + 1);
    end

    % Calculate the final neuron's output.
    z = sum(W2(:) .* h) + b2 * 16384;
    index = floor(z / 2^21);
    addr = max(0, min(255, index + 128));
    scores(p) = rom(addr + 1);
end

assert(isequal(scores, expected), ...
    'Fixed-point scores differ from the RTL testbench');

disp(table(rgb(:, 1), rgb(:, 2), rgb(:, 3), ...
    scores, scores >= 8192, ...
    'VariableNames', {'R', 'G', 'B', 'ScoreQ14', 'Class'}));

disp('PASS: MATLAB fixed-point reference matches 16 testbench scores');
end
