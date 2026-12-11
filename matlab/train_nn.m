
% COMPE572 Project 7
% Neural Network Training (3-3-1 Architecture)

clear;
clc;
close all;

rng(7);

%% Part 4: Generate Training Data

% Number of training samples
N = 3000;

% Generate random RGB pixels (3 x N)
RGB = randi([0 255], 3, N);

% Normalize RGB inputs
X = double(RGB) / 255;

% Training labels:
% 1 = Red pixel
% 0 = Non-red pixel
T = double((RGB(1,:) >= 120) & ...
           (RGB(1,:) >= 1.4 * RGB(2,:)) & ...
           (RGB(1,:) >= 1.4 * RGB(3,:)));

%% Initialize Neural Network

% Hidden layer weights and biases
W1 = [ 2  -1  -1;
      -1   2  -1;
      -1  -1   2];

b1 = [-0.5; -0.5; -0.5];

% Output layer weights and bias
W2 = [2 -1 -1];
b2 = -0.5;

%% Training Parameters

epochs = 1800;
learning_rate = 3.0;

%% Train Neural Network

for epoch = 1:epochs

    % Forward propagation
    z1 = W1 * X + b1;
    h = 1 ./ (1 + exp(-z1));

    z2 = W2 * h + b2;
    y = 1 ./ (1 + exp(-z2));

    % Backpropagation
    delta2 = y - T;

    dW2 = (delta2 * h') / N;
    db2 = mean(delta2, 2);

    delta1 = (W2' * delta2) .* h .* (1 - h);

    dW1 = (delta1 * X') / N;
    db1 = mean(delta1, 2);

    % Update weights and biases
    W1 = W1 - learning_rate * dW1;
    b1 = b1 - learning_rate * db1;

    W2 = W2 - learning_rate * dW2;
    b2 = b2 - learning_rate * db2;

    % Display training accuracy
    if mod(epoch, 300) == 0
        accuracy = mean((y >= 0.5) == T) * 100;
        fprintf('Epoch %d: Accuracy = %.2f%%\n', ...
                epoch, accuracy);
    end

end

%% Save Trained Parameters

save('trained_nn.mat', 'W1', 'b1', 'W2', 'b2');

disp('Training Complete!');
disp('Trained weights and biases saved.');

