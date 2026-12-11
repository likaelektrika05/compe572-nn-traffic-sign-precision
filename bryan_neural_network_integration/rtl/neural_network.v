`timescale 1ns/1ps 

// 3-3-1 RGB network using existing nueron.v and sigmoid_rom.v
// Parameters come from matlab/trained_image.nn.mat, rounded to signed Q5.11
// RGB is normalized to signed Q2.14 exactly as MATLAB double(rgb)/255,

module neural_network (
	input wire clk,
	input wire rst,
	input wire valid_in,
	input wire [7:0] r_in,
	input wire [7:0] g_in,
	input wire [7:0] b_in,
	output reg signed [15:0] score_out,
	output reg class_out,
	output reg valid_out
);

	// Convert and RGB value (0 to 255) to the format used by neuron.v
	function [15:0] rgb_to_q14;
		input [7:0] rgb;
		reg [31:0] numerator;
		begin
			numerator = (rgb * 32'd16384) + 32'd127;
			rgb_to_q14 = numerator / 32'd255;
		end 
	endfunction

	// Save the converted RGB inputs for next clk cycle
	reg signed [15:0] r_q, g_q, b_q;
	reg input_valid_q;

	always @(posedge clk) begin
		if(rst) begin
			r_q <= 16'sd0;
			g_q <= 16'sd0;
			b_q <= 16'sd0;
			input_valid_q <= 1'b0;
		end else begin 
			r_q <= rgb_to_q14(r_in);
			g_q <= rgb_to_q14(g_in);
			b_q <= rgb_to_q14(b_in);
			input_valid_q <= valid_in;
		end 
	end 
	
	// h0, h1, and h2 are hidden layer ouputs
	// y is the final neuron's output
	wire signed [15:0] h0, h1, h2, y;
	wire h0_valid, h1_valid, h2_valid, y_valid;

	// All three hideen nuerons receive the same RGB inputs
	// Each nueron has its own trained weights and bits

	neuron hidden0 (
		.clk(clk), .rst(rst), .valid_in(input_valid_q), 
		.x0(r_q), .x1(g_q), .x2(b_q),
		.w0(-16'sd9067), .w1(-16'sd8284), .w2(16'sd17507),
		.bias(16'sd2601), .neuron_out(h0), .valid_out(h0_valid)
	);

	 neuron hidden1 (
		.clk(clk), .rst(rst), .valid_in(input_valid_q), 
                .x0(r_q), .x1(g_q), .x2(b_q),
                .w0(-16'sd5874), .w1(-16'sd4485), .w2(16'sd8179),
                .bias(16'sd2225), .neuron_out(h1), .valid_out(h1_valid)
        );

	 neuron hidden2 (
                .clk(clk), .rst(rst), .valid_in(input_valid_q), 
                .x0(r_q), .x1(g_q), .x2(b_q),
                .w0(16'sd5338), .w1(16'sd4377), .w2(-16'sd9975),
                .bias(-16'sd1251), .neuron_out(h2), .valid_out(h2_valid)
        );


			
	neuron output0 (
		.clk(clk), .rst(rst),
		.valid_in(h0_valid & h1_valid & h2_valid),
		.x0(h0), .x1(h1), .x2(h2),
		.w0(-16'sd23264), .w1(-16'sd10802), .w2(16'sd14401),
		.bias(16'sd6758), .neuron_out(y), .valid_out(y_valid)
	);

	// Classify pixel as detected when its score is aleats 0.5
	// in number format, 0.5 is 8192
	
	always @(posedge clk) begin
		if (rst) begin 
			score_out <= 16'sd0;
			class_out <= 1'b0;
			valid_out <= 1'b0;
		end else begin
			score_out <= y;
                        class_out <= (y>=16'sd8192);
                        valid_out <= y_valid;
		end 
	end 

endmodule 
