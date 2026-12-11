
% COMPE572 Project 7
% Neural Network for Traffic Sign Color Detection
% 3-3-1 Neural Network Architecture

clear;
clc;
close all;

%% Part 1: RGB Input

% Define 8-bit RGB pixel values
R = 255;
G = 0;
B = 0;

% Combine RGB inputs into a column vector
x = [R; G; B];

% Normalize inputs to range [0, 1]
x = double(x) / 255;

% Display normalized RGB inputs
disp('Normalized RGB Inputs:');
disp(x);



%% Part 2: Load Trained Neural Network

% Load trained weights and biases
load('trained_nn.mat', 'W1', 'b1', 'W2', 'b2');

% Hidden layer
z1 = W1 * x + b1;
h = 1 ./ (1 + exp(-z1));

% Display hidden layer outputs
disp('Hidden Layer Outputs:');
disp(h);

%% Part 3: Output Layer

% Calculate output neuron
z2 = W2 * h + b2;
y = 1 / (1 + exp(-z2));

% Binary classification
if y >= 0.5
    output = 1;
else
    output = 0;
end

% Display network results
disp('Neural Network Output:');
disp(y);

disp('Binary Classification:');
disp(output);

