
% COMPE572 Project 7
% Neural Network for Traffic Sign Color Detection
% Architecture: 3-3-1

clear;
clc;
close all;

%% Part 1: Load and Prepare Training Images

% Load RGB image and labeled image
inputPicture = imread('images/training.png');
labelPicture = imread('images/labels_color.png');

% Get image dimensions
[height, width, channels] = size(inputPicture);

% Verify RGB input
assert(channels == 3, 'Input must be an RGB image.');

% Verify label dimensions
assert(size(labelPicture,1) == height && ...
       size(labelPicture,2) == width, ...
       'Image and label dimensions must match.');

% Convert RGB image to double and normalize
X = reshape(double(inputPicture) / 255, [], 3)';

% Convert label image to values between 0 and 1
if isa(labelPicture, 'uint8')
    labelPicture = double(labelPicture) / 255;
elseif isa(labelPicture, 'uint16')
    labelPicture = double(labelPicture) / 65535;
else
    labelPicture = double(labelPicture);
end

% White = detected color (1)
% Black = background (0)
if size(labelPicture,3) == 3
    labelMask = all(labelPicture >= 0.5, 3);
else
    labelMask = labelPicture >= 0.5;
end

% Convert labels to a row vector
T = reshape(double(labelMask), 1, []);

% Number of training samples
N = width * height;

% Check that both classes exist
assert(any(T == 1) && any(T == 0), ...
       'Labels must contain both white and black pixels.');

%% Display Training Data Information

fprintf('Image Width: %d\n', width);
fprintf('Image Height: %d\n', height);
fprintf('Total Training Samples: %d\n', N);

fprintf('Selected Color Pixels: %d\n', sum(T == 1));
fprintf('Background Pixels: %d\n', sum(T == 0));

fprintf('Selected Color Percentage: %.2f%%\n', ...
        mean(T == 1) * 100);

% Save data for neural network training
save('image_training_data.mat', ...
     'X', 'T', 'width', 'height');

% Save a copy of the checked label mask
imwrite(uint8(labelMask) * 255, ...
        'results/labels_checked.png');

disp('Image Training Data Prepared Successfully!');

