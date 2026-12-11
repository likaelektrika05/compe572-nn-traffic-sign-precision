`timescale 1ns / 1ps

// Connect four 4-bit neurons into a 3-3-1 RGB network.
module neural_network (
    input wire clk, rst, valid_in,
    input wire [7:0] r_in, g_in, b_in,
    output reg signed [3:0] score_out,
    output reg class_out, valid_out
);
    // Convert an RGB channel from 0-255 to Q2.2.
    function [3:0] rgb_fixed;
        input [7:0] rgb;
        begin
            rgb_fixed = (rgb + 9'd32) >> 6;
        end
    endfunction

    reg signed [3:0] r_q, g_q, b_q;
    reg input_valid_q;

    always @(posedge clk) begin
        if (rst) begin
            r_q <= 0; g_q <= 0; b_q <= 0;
            input_valid_q <= 0;
        end else begin
            r_q <= rgb_fixed(r_in);
            g_q <= rgb_fixed(g_in);
            b_q <= rgb_fixed(b_in);
            input_valid_q <= valid_in;
        end
    end

    // Three hidden neurons feed the output neuron.
    wire signed [3:0] h0, h1, h2, y;
    wire h0_valid, h1_valid, h2_valid, y_valid;

    neuron hidden0 (
        .clk(clk), .rst(rst), .valid_in(input_valid_q),
        .x0(r_q), .x1(g_q), .x2(b_q),
        .w0(-4'sd2), .w1(-4'sd2), .w2(4'sd4),
        .bias(4'sd1), .neuron_out(h0), .valid_out(h0_valid)
    );

    neuron hidden1 (
        .clk(clk), .rst(rst), .valid_in(input_valid_q),
        .x0(r_q), .x1(g_q), .x2(b_q),
        .w0(-4'sd1), .w1(-4'sd1), .w2(4'sd2),
        .bias(4'sd1), .neuron_out(h1), .valid_out(h1_valid)
    );

    neuron hidden2 (
        .clk(clk), .rst(rst), .valid_in(input_valid_q),
        .x0(r_q), .x1(g_q), .x2(b_q),
        .w0(4'sd1), .w1(4'sd1), .w2(-4'sd2),
        .bias(4'sd0), .neuron_out(h2), .valid_out(h2_valid)
    );

    neuron output0 (
        .clk(clk), .rst(rst),
        .valid_in(h0_valid & h1_valid & h2_valid),
        .x0(h0), .x1(h1), .x2(h2),
        .w0(-4'sd6), .w1(-4'sd3), .w2(4'sd4),
        .bias(4'sd2), .neuron_out(y), .valid_out(y_valid)
    );

    // A score of 2 is 0.5 in Q2.2.
    always @(posedge clk) begin
        if (rst) begin
            score_out <= 0;
            class_out <= 0;
            valid_out <= 0;
        end else begin
            score_out <= y;
            class_out <= (y >= 4'sd2);
            valid_out <= y_valid;
        end
    end
endmodule
