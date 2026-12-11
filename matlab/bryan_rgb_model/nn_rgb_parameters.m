function p = nn_rgb_parameters()
%NN_RGB_PARAMETERS Fixed parameters from FPGA_plain/nn_rgb.vhd.

p.hiddenW = int32([ ...
      29,  -45,  -87; ...
    -361,  126,  371; ...
    -313,   96,  337]);
p.hiddenB = int32([-18227; 2845; 4513]);

p.outputW = int32([51, -158, -129]);
p.outputB = int32(41760);
end

