`timescale 1ns / 1ps

// Self-checking, back-to-back pixel test of the team's neuron/ROM and top.
// Expected scores were calculated independently from trained_image_nn.mat
// using the same Q2.14 input and Q5.11 parameter rounding and the RTL ROM.
module neural_network_tb;
    reg clk = 1'b0;
    always #2.5 clk = ~clk; // 200 MHz

    reg rst = 1'b1;
    reg valid_in = 1'b0;
    reg [7:0] r_in = 0, g_in = 0, b_in = 0;
    wire signed [15:0] score_out;
    wire class_out, valid_out;

    neural_network dut (
        .clk(clk), .rst(rst), .valid_in(valid_in),
        .r_in(r_in), .g_in(g_in), .b_in(b_in),
        .score_out(score_out), .class_out(class_out), .valid_out(valid_out)
    );

    localparam N = 16;
    reg [7:0] r [0:N-1], g [0:N-1], b [0:N-1];
    reg [15:0] expected_score [0:N-1];
    reg expected_class [0:N-1];
    integer cycle, idx, failures;

    // Store one RGB test pizel and its expected Result
    task vector;
        input integer i;
        input [7:0] vr, vg, vb;
        input [15:0] score;
        input predicted;
        begin
            r[i] = vr; g[i] = vg; b[i] = vb;
            expected_score[i] = score;
            expected_class[i] = predicted;
        end
    endtask

    initial begin
        vector( 0,   0,   0,   0,    15, 0);
        vector( 1, 255, 255, 255,    38, 0);
        vector( 2, 255,   0,   0, 16378, 1);
        vector( 3,   0, 255,   0, 16370, 1);
        vector( 4,   0,   0, 255,     5, 0);
        vector( 5, 255, 255,   0, 16378, 1);
        vector( 6,   0, 255, 255,     5, 0);
        vector( 7, 255,   0, 255,     5, 0);
        vector( 8, 128, 128, 128,    25, 0);
        vector( 9, 120,   0,   0, 14731, 1);
        vector(10, 119,   0,   0, 14431, 1);
        vector(11, 180,  60,  40, 16234, 1);
        vector(12, 180, 160,  20, 16378, 1);
        vector(13,  40, 120,  40,  2426, 0);
        vector(14,  90,  90,  90,    20, 0);
        vector(15, 254, 100,  40, 16378, 1);

        failures = 0;
        repeat (2) @(posedge clk);
        @(negedge clk); rst = 1'b0;

        // Input register (1), hidden neuron (3), output neuron (3),
        // classifier (1): input accepted at edge 0 appears at edge 7.
        for (cycle = 0; cycle < N + 7; cycle = cycle + 1) begin
            @(negedge clk);
            if (cycle < N) begin
                r_in = r[cycle]; g_in = g[cycle]; b_in = b[cycle];
                valid_in = 1'b1;
            end else begin
                r_in = 0; g_in = 0; b_in = 0;
                valid_in = 1'b0;
            end
            @(posedge clk);
            #0.1;
            if (cycle >= 7 && cycle < N + 7) begin
                idx = cycle - 7;
                if (valid_out !== 1'b1 ||
                    score_out !== expected_score[idx] ||
                    class_out !== expected_class[idx]) begin
                    $display("FAIL pixel %0d RGB=(%0d,%0d,%0d): score=%0d class=%b valid=%b, expected score=%0d class=%b",
                        idx, r[idx], g[idx], b[idx], score_out, class_out,
                        valid_out, expected_score[idx], expected_class[idx]);
                    failures = failures + 1;
                end else
                    $display("PASS pixel %0d: score=%0d class=%b", idx, score_out, class_out);
            end else if (valid_out !== 1'b0) begin
                $display("FAIL unexpected valid at cycle %0d", cycle);
                failures = failures + 1;
            end
        end
        @(negedge clk); valid_in = 1'b0;
        @(posedge clk); #0.1;
        if (valid_out !== 1'b0) begin
            $display("FAIL valid_out did not clear after final pixel");
            failures = failures + 1;
        end
        if (failures == 0)
            $display("PASS: 16 consecutive RGB vectors, score, class, and valid timing");
        else
            $fatal(1, "FAIL: %0d neural network checks", failures);
        $finish;
    end
endmodule

