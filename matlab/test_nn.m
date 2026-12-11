
% COMPE572 Project 7
% Neural Network Testing

clear;
clc;
close all;

rng(42);

%% Part 6: Generate Test Data

% Number of test samples
N = 3000;

% Generate new random RGB samples
RGB = randi([0 255], 3, N);

% Normalize inputs
X = double(RGB) / 255;

% Expected labels
T = double((RGB(1,:) >= 120) & ...
           (RGB(1,:) >= 1.4 * RGB(2,:)) & ...
           (RGB(1,:) >= 1.4 * RGB(3,:)));

%% Load Trained Neural Network

load('trained_nn.mat', 'W1', 'b1', 'W2', 'b2');

%% Forward Propagation

% Hidden layer
z1 = W1 * X + b1;
h = 1 ./ (1 + exp(-z1));

% Output layer
z2 = W2 * h + b2;
y = 1 ./ (1 + exp(-z2));

% Binary classification
predictions = double(y >= 0.5);

%% Evaluate Accuracy

accuracy = mean(predictions == T) * 100;

% Count correct and incorrect predictions
correct = sum(predictions == T);
incorrect = sum(predictions ~= T);

% Accuracy for each class
red_idx = (T == 1);
other_idx = (T == 0);

red_accuracy = mean(predictions(red_idx) == T(red_idx)) * 100;
other_accuracy = mean(predictions(other_idx) == T(other_idx)) * 100;

%% Display Results

fprintf('Total Test Samples: %d\n', N);
fprintf('Correct Predictions: %d\n', correct);
fprintf('Incorrect Predictions: %d\n', incorrect);
fprintf('Test Accuracy: %.2f%%\n', accuracy);

fprintf('Red Samples: %d\n', sum(red_idx));
fprintf('Non-Red Samples: %d\n', sum(other_idx));
fprintf('Red Accuracy: %.2f%%\n', red_accuracy);
fprintf('Non-Red Accuracy: %.2f%%\n', other_accuracy);

