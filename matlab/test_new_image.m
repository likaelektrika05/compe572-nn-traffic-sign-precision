
% COMPE572 Project 7
% Test Trained 3-3-1 Neural Network on New Image

clear;
clc;
close all;

%% Part 1: Load New Test Image

img = imread('images/test_sign.jpg');

% Get image dimensions
[height, width, channels] = size(img);

assert(channels == 3, 'Image must be RGB.');

% Convert image pixels into normalized RGB inputs
X = reshape(double(img) / 255, [], 3)';

fprintf('Image Width: %d\n', width);
fprintf('Image Height: %d\n', height);
fprintf('Total Pixels: %d\n', width * height);

%% Part 2: Load Trained Network

load('trained_image_nn.mat', 'W1', 'b1', 'W2', 'b2');

%% Part 3: Forward Propagation

% Hidden layer (3 neurons)
z1 = W1 * X + b1;
h = 1 ./ (1 + exp(-z1));

% Output layer (1 neuron)
z2 = W2 * h + b2;
y = 1 ./ (1 + exp(-z2));

%% Part 4: Binary Classification

% Threshold output at 0.5
predictions = y >= 0.5;

% Reshape results into an image
outputMask = reshape(predictions, height, width);

%% Part 5: Save Results

imwrite(uint8(outputMask) * 255, ...
        'results/test_sign_prediction.png');

fprintf('Detected Yellow Pixels: %d\n', sum(predictions));
fprintf('Other Pixels: %d\n', sum(~predictions));

disp('New Image Testing Complete!');

