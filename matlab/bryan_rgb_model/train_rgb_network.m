function model = train_rgb_network(imageFilename, labelFilename, varargin)
%TRAIN_RGB_NETWORK Train a visible, toolbox-free 3-3-1 neural network.
% White label pixels are the target color; black pixels are background.

p = inputParser;
addParameter(p, 'Epochs', 400);
addParameter(p, 'LearningRate', 0.5);
addParameter(p, 'SampleLimit', 100000);
addParameter(p, 'Seed', 123456);
parse(p, varargin{:});

rgb = imread(imageFilename);
labelsImage = imread(labelFilename);
if size(rgb, 1) ~= size(labelsImage, 1) || ...
        size(rgb, 2) ~= size(labelsImage, 2)
    error('Training and label images must have the same width and height.');
end

x = reshape(double(rgb(:, :, 1:3)), [], 3) / 255;
if ndims(labelsImage) == 3
    positive = labelsImage(:, :, 2) > 0;
else
    positive = labelsImage > 0;
end
y = 0.01 + 0.98 * double(positive(:));

rng(p.Results.Seed, 'twister');
sampleLimit = min(p.Results.SampleLimit, size(x, 1));
if sampleLimit < size(x, 1)
    positiveIndex = find(y > 0.5);
    negativeIndex = find(y <= 0.5);
    positiveCount = min(numel(positiveIndex), floor(sampleLimit / 2));
    negativeCount = min(numel(negativeIndex), sampleLimit - positiveCount);
    index = [positiveIndex(randperm(numel(positiveIndex), positiveCount)); ...
             negativeIndex(randperm(numel(negativeIndex), negativeCount))];
    index = index(randperm(numel(index)));
    x = x(index, :);
    y = y(index);
end

model.W1 = rand(3, 3) - 0.5;
model.b1 = rand(1, 3) - 0.5;
model.W2 = rand(3, 1) - 0.5;
model.b2 = rand(1, 1) - 0.5;
model.loss = zeros(p.Results.Epochs, 1);

alpha = p.Results.LearningRate;
n = size(x, 1);
for epoch = 1:p.Results.Epochs
    z1 = x * model.W1 + model.b1;
    a1 = sigmoid_local(z1);
    z2 = a1 * model.W2 + model.b2;
    yhat = sigmoid_local(z2);

    % Mean-square-error backpropagation.
    d2 = (2 / n) * (yhat - y) .* yhat .* (1 - yhat);
    dW2 = a1.' * d2;
    db2 = sum(d2, 1);
    d1 = (d2 * model.W2.') .* a1 .* (1 - a1);
    dW1 = x.' * d1;
    db1 = sum(d1, 1);

    model.W2 = model.W2 - alpha * dW2;
    model.b2 = model.b2 - alpha * db2;
    model.W1 = model.W1 - alpha * dW1;
    model.b1 = model.b1 - alpha * db1;
    model.loss(epoch) = mean((yhat - y).^2);

    if epoch == 1 || mod(epoch, 25) == 0 || epoch == p.Results.Epochs
        accuracy = mean((yhat >= 0.5) == (y >= 0.5));
        fprintf('Epoch %d/%d, loss %.6f, accuracy %.2f %%\n', ...
            epoch, p.Results.Epochs, model.loss(epoch), 100 * accuracy);
    end
end

save('trained_rgb_model.mat', 'model');
figure('Name', 'Training Loss');
plot(model.loss, 'LineWidth', 1.5); grid on;
xlabel('Epoch'); ylabel('Mean-square error'); title('Training loss');
end

function y = sigmoid_local(z)
y = 1 ./ (1 + exp(-z));
end

