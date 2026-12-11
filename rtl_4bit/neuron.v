`timescale 1ns / 1ps

module neuron(
    input wire clk,
    input wire rst,
    input wire valid_in,

    input wire signed [3:0] x0,
    input wire signed [3:0] x1,
    input wire signed [3:0] x2,

    input wire signed [3:0] w0,
    input wire signed [3:0] w1,
    input wire signed [3:0] w2,

    input wire signed [3:0] bias,

    output reg signed [3:0] neuron_out,
    output reg valid_out
);

    // Stage 1: Multiplication
    reg signed [7:0] product0;
    reg signed [7:0] product1;
    reg signed [7:0] product2;
    reg signed [3:0] bias_reg;

    reg valid1;
    reg valid2;

    // Stage 2: Addition and bias
    wire signed [8:0] sum01;
    wire signed [9:0] product_sum;
    wire signed [9:0] bias_extended;
    wire signed [9:0] bias_aligned;
    wire signed [9:0] z_next;

    reg signed [9:0] z;

    assign sum01 = $signed({product0[7], product0})
                 + $signed({product1[7], product1});

    assign product_sum = $signed({sum01[8], sum01})
                       + $signed({{2{product2[7]}}, product2});

    assign bias_extended = bias_reg;
    assign bias_aligned = bias_extended <<< 2;

    assign z_next = product_sum + bias_aligned;

    // Stage 3: Sigmoid ROM
    wire signed [12:0] z_extended;
    wire signed [12:0] z_index;
    wire [7:0] rom_addr;
    wire [3:0] sigmoid_value;

    // Convert accumulator to ROM index
    assign z_extended = z;
    assign z_index = z_extended <<< 3;

    // Limit address to 0 through 255
    assign rom_addr = (z_index < -13'sd128) ? 8'd0 :
                      (z_index > 13'sd127)  ? 8'd255 :
                      (z_index + 13'sd128);

    sigmoid_rom U0 (
        .addr(rom_addr),
        .sigmoid_out(sigmoid_value)
    );

    // Pipeline registers
    always @(posedge clk) begin
        if (rst) begin
            product0 <= 0;
            product1 <= 0;
            product2 <= 0;
            bias_reg <= 0;
            z <= 0;
            neuron_out <= 0;

            valid1 <= 0;
            valid2 <= 0;
            valid_out <= 0;
        end
        else begin
            // Stage 1
            product0 <= x0 * w0;
            product1 <= x1 * w1;
            product2 <= x2 * w2;
            bias_reg <= bias;
            valid1 <= valid_in;

            // Stage 2
            z <= z_next;
            valid2 <= valid1;

            // Stage 3
            neuron_out <= sigmoid_value;
            valid_out <= valid2;
        end
    end

endmodule


	
