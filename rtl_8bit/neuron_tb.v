
`timescale 1ns / 1ps

module neuron_tb;

    // Clock, reset, and valid
    reg clk, rst, valid_in;

    // Neuron inputs
    reg signed [7:0] x0, x1, x2;

    // Weights and bias
    reg signed [7:0] w0, w1, w2;
    reg signed [7:0] bias;

    // Neuron outputs
    wire signed [7:0] neuron_out;
    wire valid_out;

    integer passed, failed;

    // 200 MHz clock
    always #2.5 clk = ~clk;

    // Instantiate neuron
    neuron U0 (
        .clk(clk),
        .rst(rst),
        .valid_in(valid_in),

        .x0(x0),
        .x1(x1),
        .x2(x2),

        .w0(w0),
        .w1(w1),
        .w2(w2),

        .bias(bias),

        .neuron_out(neuron_out),
        .valid_out(valid_out)
    );

    // Task to test one neuron calculation
    task run_test;
        input [8*32-1:0] test_name;
        input signed [7:0] tx0, tx1, tx2;
        input signed [7:0] tw0, tw1, tw2;
        input signed [7:0] tbias;
        input [7:0] expected;
        input [7:0] expected_addr;

        begin
            @(negedge clk);

            x0 = tx0;
            x1 = tx1;
            x2 = tx2;

            w0 = tw0;
            w1 = tw1;
            w2 = tw2;
            bias = tbias;

            valid_in = 1;

            // Stage 1 accepts the input
            @(posedge clk);

            // Send only one valid input
            @(negedge clk);
            valid_in = 0;

            // Wait for stages 2 and 3
            repeat(2) @(posedge clk);
            #0.1;

            if (valid_out !== 1'b1 ||
                neuron_out !== expected ||
                U0.rom_addr !== expected_addr) begin

                $display("FAIL: %0s", test_name);
                $display("Expected = %d", expected);
                $display("Actual   = %d", neuron_out);
                $display("Expected ROM address = %d", expected_addr);
                $display("Actual ROM address   = %d", U0.rom_addr);
                failed = failed + 1;
            end
            else begin
                $display("PASS: %0s | Output = %d",
                         test_name, neuron_out);
                passed = passed + 1;
            end

            // Valid should return low
            @(posedge clk);
            #0.1;

            if (valid_out !== 1'b0) begin
                $display("FAIL: valid_out did not clear");
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        // Initialize
        clk = 0;
        rst = 1;
        valid_in = 0;

        x0 = 0;
        x1 = 0;
        x2 = 0;

        w0 = 0;
        w1 = 0;
        w2 = 0;
        bias = 0;

        passed = 0;
        failed = 0;

        // Reset for two clock cycles
        repeat(2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // Test 1: z = 0
        run_test("Zero input",
                 0, 0, 0,
                 0, 0, 0,
                 0, 8'd32, 8'd128);

        // Test 2: z = +1
        run_test("Positive weight",
                 8'sd64, 0, 0,
                 8'sd8, 0, 0,
                 0, 8'd47, 8'd144);

        // Test 3: z = -1
        run_test("Negative weight",
                 8'sd64, 0, 0,
                 -8'sd8, 0, 0,
                 0, 8'd17, 8'd112);

        // Test 4: z = +0.5
        run_test("Multiple products",
                 8'sd32, 8'sd32, 0,
                 8'sd16, -8'sd8, 0,
                 0, 8'd40, 8'd136);

        // Test 5: z = +2
        run_test("Positive bias",
                 0, 0, 0,
                 0, 0, 0,
                 8'sd16, 8'd56, 8'd160);

        // Test 6: z = -2
        run_test("Negative bias",
                 0, 0, 0,
                 0, 0, 0,
                 -8'sd16, 8'd8, 8'd96);

        // Test 7: z = 0 using all three products
        run_test("All three products and bias",
                 8'sd32, 8'sd16, 8'sd32,
                 8'sd16, -8'sd16, 8'sd8,
                 -8'sd8, 8'd32, 8'd128);

        // Test 8: z exceeds positive ROM range
        run_test("Positive saturation",
                 8'sd64, 0, 0,
                 8'sd112, 0, 0,
                 0, 8'd64, 8'd255);

        // Test 9: z exceeds negative ROM range
        run_test("Negative saturation",
                 8'sd64, 0, 0,
                 -8'sd112, 0, 0,
                 0, 8'd0, 8'd0);

        // Final results
        $display("------------------------");
        $display("Passed = %0d", passed);
        $display("Failed = %0d", failed);
        $display("------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTBENCH FAILED");

        $finish;
    end

endmodule

