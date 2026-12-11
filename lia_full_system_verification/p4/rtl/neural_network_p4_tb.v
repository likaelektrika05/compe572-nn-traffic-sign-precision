`timescale 1ns / 1ps

// COMPE 572 Project 7 - Project 4 testbench for any bit width (Lia Surguladze)
// Same checks as ../../rtl/neural_network_full_tb.v. Set W = score_out width (16, 8 or 4).
//
// Reads test vectors from vectors.hex. Each line:  RR GG BB SSSS C
//   RR GG BB = pixel, SSSS = expected Q2.14 score (bit-exact model), C = expected class
//
// Checks, for every pixel:
//   1. score_out matches the bit-exact golden model
//   2. class_out matches (score >= 0.5)
//   3. latency is exactly LATENCY clock cycles (7)
//   4. outputs come out in order, none lost, none extra
// Pixels are streamed at 200 MHz with random idle cycles (valid_in = 0) mixed in.
// Phase 2 asserts reset in the middle of a burst and checks the pipeline clears.
//
// Plain Verilog-2001: runs on Xcelium (xrun) and Icarus Verilog.

module neural_network_p4_tb;

    parameter W         = 16;        // bit width of score_out
    parameter N_MAX     = 90000;     // max vectors in the file
    parameter LATENCY   = 7;         // input reg(1) + hidden(3) + output(3) - classifier reg counted in output edge
    parameter IDLE_PCT  = 20;        // % of cycles with valid_in = 0

    reg clk = 1'b0;
    always #2.5 clk = ~clk;          // 200 MHz

    reg        rst = 1'b1;
    reg        valid_in = 1'b0;
    reg  [7:0] r_in = 0, g_in = 0, b_in = 0;
    wire signed [W-1:0] score_out;
    wire       class_out, valid_out;

    neural_network dut (
        .clk(clk), .rst(rst), .valid_in(valid_in),
        .r_in(r_in), .g_in(g_in), .b_in(b_in),
        .score_out(score_out), .class_out(class_out), .valid_out(valid_out)
    );

    // Vector memory: 5 words per vector
    reg [15:0] mem [0:5*N_MAX-1];
    integer n_vec;

    // Scoreboard
    integer sent, received, errors, score_err, class_err, lat_err, extra_err;
    integer cycle;
    integer send_cycle [0:N_MAX-1];
    integer n_class1;
    integer fd_out;
    integer seed;
    integer i;
    reg     checking;

    // Cycle counter
    always @(posedge clk) cycle <= cycle + 1;

    // ---------------- Output monitor ----------------
    always @(posedge clk) begin
        #0.1;
        if (checking && !rst && valid_out) begin
            if (received >= sent) begin
                $display("ERROR: extra valid_out at cycle %0d", cycle);
                extra_err = extra_err + 1;
            end else begin
                if (score_out !== mem[5*received+3][W-1:0]) begin
                    if (score_err < 10)
                        $display("ERROR pixel %0d RGB=(%0d,%0d,%0d): score=%0d expected=%0d",
                                 received, mem[5*received], mem[5*received+1], mem[5*received+2],
                                 score_out, $signed(mem[5*received+3][W-1:0]));
                    score_err = score_err + 1;
                end
                if (class_out !== mem[5*received+4][0]) begin
                    if (class_err < 10)
                        $display("ERROR pixel %0d: class=%b expected=%b",
                                 received, class_out, mem[5*received+4][0]);
                    class_err = class_err + 1;
                end
                if (cycle - send_cycle[received] != LATENCY) begin
                    if (lat_err < 10)
                        $display("ERROR pixel %0d: latency=%0d expected=%0d",
                                 received, cycle - send_cycle[received], LATENCY);
                    lat_err = lat_err + 1;
                end
                if (class_out === 1'b1) n_class1 = n_class1 + 1;
                $fwrite(fd_out, "%0d %0d %0d %0d %0d\n",
                        mem[5*received], mem[5*received+1], mem[5*received+2],
                        score_out, class_out);
                received = received + 1;
            end
        end
    end

    // ---------------- Stimulus ----------------
    initial begin
        for (i = 0; i < 5*N_MAX; i = i + 1) mem[i] = 16'hxxxx;
        $readmemh("vectors.hex", mem);
        n_vec = 0;
        while (n_vec < N_MAX && mem[5*n_vec] !== 16'hxxxx) n_vec = n_vec + 1;
        $display("Loaded %0d test vectors", n_vec);

        fd_out = $fopen("rtl_output.txt", "w");
        seed = 572;
        cycle = 0; sent = 0; received = 0;
        score_err = 0; class_err = 0; lat_err = 0; extra_err = 0; n_class1 = 0;
        checking = 1'b1;

        // Reset
        repeat (3) @(posedge clk);
        @(negedge clk) rst = 1'b0;

        // ===== Phase 1: stream every vector with random idle cycles =====
        while (sent < n_vec) begin
            @(negedge clk);
            if (($random(seed) % 100 + 100) % 100 < IDLE_PCT) begin
                valid_in = 1'b0;
                r_in = $random(seed); g_in = $random(seed); b_in = $random(seed); // junk data while idle
            end else begin
                r_in = mem[5*sent]; g_in = mem[5*sent+1]; b_in = mem[5*sent+2];
                valid_in = 1'b1;
                send_cycle[sent] = cycle + 1;   // accepted on the next posedge
                sent = sent + 1;
            end
        end
        @(negedge clk) valid_in = 1'b0;
        repeat (LATENCY + 3) @(posedge clk);
        #0.5;

        $display("--------------------------------------------------");
        $display("PHASE 1: streaming test (%0d%% idle cycles)", IDLE_PCT);
        $display("  pixels sent          : %0d", sent);
        $display("  pixels received      : %0d", received);
        $display("  score mismatches     : %0d", score_err);
        $display("  class mismatches     : %0d", class_err);
        $display("  latency errors       : %0d", lat_err);
        $display("  extra outputs        : %0d", extra_err);
        $display("  pixels classed white : %0d", n_class1);
        $fclose(fd_out);

        // ===== Phase 2: reset in the middle of a burst =====
        checking = 1'b0;
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            r_in = mem[0]; g_in = mem[1]; b_in = mem[2]; valid_in = 1'b1;
        end
        @(negedge clk) begin valid_in = 1'b0; rst = 1'b1; end
        @(posedge clk); #0.1;
        if (valid_out !== 1'b0 || score_out !== 0 || class_out !== 1'b0) begin
            $display("ERROR: outputs not cleared by reset");
            extra_err = extra_err + 1;
        end
        @(negedge clk) rst = 1'b0;
        // No stale results should come out after reset is released
        for (i = 0; i < LATENCY + 3; i = i + 1) begin
            @(posedge clk); #0.1;
            if (valid_out !== 1'b0) begin
                $display("ERROR: stale valid_out %0d cycles after reset", i);
                extra_err = extra_err + 1;
            end
        end
        // Pipeline still works after reset: first test vector again
        @(negedge clk) begin r_in = mem[0]; g_in = mem[1]; b_in = mem[2]; valid_in = 1'b1; end
        @(negedge clk) valid_in = 1'b0;
        repeat (LATENCY) @(posedge clk); #0.1;
        if (valid_out !== 1'b1 || score_out !== mem[3][W-1:0] || class_out !== mem[4][0]) begin
            $display("ERROR: pipeline wrong after reset (valid=%b score=%0d class=%b)",
                     valid_out, score_out, class_out);
            extra_err = extra_err + 1;
        end
        $display("PHASE 2: mid-stream reset test %s", (extra_err == 0) ? "passed" : "FAILED");

        errors = score_err + class_err + lat_err + extra_err + (sent - received);
        $display("--------------------------------------------------");
        if (errors == 0)
            $display("ALL CHECKS PASSED: %0d pixels bit-exact, latency %0d cycles, reset OK", received, LATENCY);
        else
            $display("VERIFICATION FAILED: %0d errors", errors);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule
