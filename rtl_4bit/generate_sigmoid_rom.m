

% Generate 4-bit sigmoid ROM for Verilog

fid = fopen('sigmoid_rom.v', 'w');

% Module declaration
fprintf(fid, 'module sigmoid_rom(\n');
fprintf(fid, '    input wire [7:0] addr,\n');
fprintf(fid, '    output reg [3:0] sigmoid_out\n');
fprintf(fid, ');\n\n');

fprintf(fid, '    always @(*) begin\n');
fprintf(fid, '        case (addr)\n');

% Generate 256 sigmoid values
for addr = 0:255

    % Convert ROM address to z (-8 to 7.9375)
    z = (addr - 128) / 16;

    % Calculate sigmoid
    y = 1 / (1 + exp(-z));

    % Convert to Q2.2 fixed-point
    y_fixed = round(y * 2^2);

    % Write ROM entry
    fprintf(fid, ...
        '            8''d%d: sigmoid_out = 4''d%d;\n', ...
        addr, y_fixed);
end

fprintf(fid, '            default: sigmoid_out = 4''d0;\n');
fprintf(fid, '        endcase\n');
fprintf(fid, '    end\n');
fprintf(fid, 'endmodule\n');

fclose(fid);

disp('4-bit sigmoid ROM generated successfully');
