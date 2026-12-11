
% COMPE572 Project 7
% 3-3-1 Neural Network Training Using RGB Images

clear;
clc;
close all;

rng(7);

%% Part 1: Load Training Data

load('image_training_data.mat', 'X', 'T', 'width', 'height');

N = size(X, 2);

fprintf('Total Image Pixels: %d\n', N);

%% Part 2: Split Training and Validation Data

% Use 80% for training and 20% for validation
indices = randperm(N);
nTrain = floor(0.8 * N);

trainIdx = indices(1:nTrain);
valIdx = indices(nTrain+1:end);

% Separate selected-color and background pixels
colorIdx = trainIdx(T(trainIdx) == 1);
backgroundIdx = trainIdx(T(trainIdx) == 0);

assert(~isempty(colorIdx) && ~isempty(backgroundIdx), ...
       'Training requires both pixel categories.');

% Balance training samples between both categories
samplesPerClass = min([2500, numel(colorIdx), ...
                       numel(backgroundIdx)]);

fprintf('Samples Per Class: %d\n', samplesPerClass);

%% Part 3: Initialize 3-3-1 Neural Network

% Input to hidden layer
W1 = 0.5 * randn(3, 3);
b1 = zeros(3, 1);

% Hidden to output layer
W2 = 0.5 * randn(1, 3);
b2 = 0;

%% Part 4: Training Parameters

epochs = 1800;
learning_rate = 2.0;

lossHistory = zeros(epochs, 1);

%% Part 5: Train Neural Network

for epoch = 1:epochs

    % Randomly select balanced training samples
    colorPick = colorIdx(randperm(numel(colorIdx), ...
                       samplesPerClass));

    backgroundPick = backgroundIdx( ...
                     randperm(numel(backgroundIdx), ...
                     samplesPerClass));

    batchIdx = [colorPick, backgroundPick];

    Xbatch = X(:, batchIdx);
    Tbatch = T(:, batchIdx);

    M = size(Xbatch, 2);

    % Forward propagation: Hidden layer
    z1 = W1 * Xbatch + b1;
    h = 1 ./ (1 + exp(-z1));

    % Forward propagation: Output layer
    z2 = W2 * h + b2;
    y = 1 ./ (1 + exp(-z2));

    % Binary cross entropy loss
    ySafe = min(max(y, 1e-9), 1 - 1e-9);

    loss = -mean(Tbatch .* log(ySafe) + ...
           (1 - Tbatch) .* log(1 - ySafe));

    lossHistory(epoch) = loss;

    % Backpropagation: Output layer
    delta2 = y - Tbatch;

    dW2 = (delta2 * h') / M;
    db2 = mean(delta2, 2);

    % Backpropagation: Hidden layer
    delta1 = (W2' * delta2) .* h .* (1 - h);

    dW1 = (delta1 * Xbatch') / M;
    db1 = mean(delta1, 2);

    % Update weights and biases
    W1 = W1 - learning_rate * dW1;
    b1 = b1 - learning_rate * db1;

    W2 = W2 - learning_rate * dW2;
    b2 = b2 - learning_rate * db2;

    % Display training progress
    if mod(epoch, 300) == 0

        trainAccuracy = mean((y >= 0.5) == Tbatch) * 100;

        fprintf('Epoch %d | Loss: %.4f | Accuracy: %.2f%%\n', ...
                epoch, loss, trainAccuracy);
    end

end

%% Part 6: Validate Trained Network

Xval = X(:, valIdx);
Tval = T(:, valIdx);

z1 = W1 * Xval + b1;
h = 1 ./ (1 + exp(-z1));

z2 = W2 * h + b2;
yval = 1 ./ (1 + exp(-z2));

predVal = double(yval >= 0.5);

accuracy = mean(predVal == Tval) * 100;

TP = sum((predVal == 1) & (Tval == 1));
TN = sum((predVal == 0) & (Tval == 0));
FP = sum((predVal == 1) & (Tval == 0));
FN = sum((predVal == 0) & (Tval == 1));

precision = TP / max(TP + FP, 1);
recall = TP / max(TP + FN, 1);

fprintf('\nValidation Results:\n');
fprintf('Accuracy: %.2f%%\n', accuracy);
fprintf('Precision: %.2f%%\n', precision * 100);
fprintf('Recall: %.2f%%\n', recall * 100);
fprintf('True Positives: %d\n', TP);
fprintf('True Negatives: %d\n', TN);
fprintf('False Positives: %d\n', FP);
fprintf('False Negatives: %d\n', FN);

%% Part 7: Generate Output Image

% Run the network on every image pixel
z1 = W1 * X + b1;
h = 1 ./ (1 + exp(-z1));

z2 = W2 * h + b2;
y = 1 ./ (1 + exp(-z2));

% Convert sigmoid output into binary values
predictions = y >= 0.5;

% Restore original image dimensions
outputMask = reshape(predictions, height, width);

% Save black and white detection image
imwrite(uint8(outputMask) * 255, ...
        'results/predicted_image.png');

%% Part 8: Save Trained Network

save('trained_image_nn.mat', ...
     'W1', 'b1', 'W2', 'b2', 'lossHistory');

disp('Training Complete!');
disp('Trained network saved.');
disp('Predicted image saved.');

