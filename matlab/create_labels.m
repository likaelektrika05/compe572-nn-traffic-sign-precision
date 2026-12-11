
% COMPE572 Project 7
% Create Training Labels for Yellow Color Detection

clear;
clc;
close all;

%% Part 2: Generate Binary Label Image

% Load original RGB image
img = imread('images/training.png');

% Convert RGB image to HSV color space
hsv_img = rgb2hsv(img);

% Extract HSV channels
H = hsv_img(:,:,1);
S = hsv_img(:,:,2);
V = hsv_img(:,:,3);

% Identify yellow pixels
yellowMask = (H >= 0.105) & (H <= 0.19) & ...
             (S >= 0.35) & (V >= 0.35);

% Convert binary mask to black and white
labelPicture = uint8(yellowMask) * 255;

% Save labeled image
imwrite(labelPicture, 'images/labels_color.png');

% Display results
fprintf('Total Pixels: %d\n', numel(yellowMask));
fprintf('Yellow Pixels: %d\n', sum(yellowMask(:)));
fprintf('Background Pixels: %d\n', sum(~yellowMask(:)));

disp('Label Image Created Successfully!');

