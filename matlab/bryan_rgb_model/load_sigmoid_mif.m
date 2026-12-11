function lut = load_sigmoid_mif(filename)
%LOAD_SIGMOID_MIF Read the 16384 x 8-bit sigmoid lookup table.

if nargin < 1
    here = fileparts(mfilename('fullpath'));
    filename = fullfile(here, 'sigmoid_14_bit.mif');
end

text = fileread(filename);
tokens = regexp(text, '(?m)^\s*(\d+)\s*:\s*(\d+)\s*;', 'tokens');

lut = zeros(16384, 1, 'uint8');
for k = 1:numel(tokens)
    address = str2double(tokens{k}{1});
    value = str2double(tokens{k}{2});
    if address >= 0 && address < 16384
        lut(address + 1) = uint8(value);
    end
end

if numel(tokens) ~= 16384
    error('Expected 16384 ROM entries, but found %d.', numel(tokens));
end
end

