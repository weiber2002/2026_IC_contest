`timescale 1ns/1ps
module tb_sqrt;

    reg         clk, rst;
    reg  [49:0] sqrt_in;
    reg         sqrt_in_valid;
    wire [24:0] sqrt_out;
    wire        sqrt_out_valid;

    integer errors;

    sqrt dut (
        .clk            (clk),
        .rst          (rst),
        .sqrt_in        (sqrt_in),
        .sqrt_in_valid  (sqrt_in_valid),
        .sqrt_out       (sqrt_out),
        .sqrt_out_valid (sqrt_out_valid)
    );

    // 10 ns clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // reference integer sqrt (floor) -- Newton's method, no bit truncation
    function [24:0] ref_isqrt;
        input [49:0] x;
        reg   [49:0] x0, x1;
        begin
            if (x == 0) begin
                ref_isqrt = 25'd0;
            end else begin
                x0 = x;
                x1 = (x0 + x / x0) >> 1;
                while (x1 < x0) begin
                    x0 = x1;
                    x1 = (x0 + x / x0) >> 1;
                end
                ref_isqrt = x0[24:0];
            end
        end
    endfunction

    // drive one value, wait for valid, check
    task run_one;
        input [49:0] x;
        reg   [24:0] expected;
        begin
            @(posedge clk);
            sqrt_in       <= x;
            sqrt_in_valid <= 1'b1;
            @(posedge clk);
            sqrt_in_valid <= 1'b0;
            sqrt_in       <= 50'd0;

            wait (sqrt_out_valid == 1'b1);
            #1;
            expected = ref_isqrt(x);
            if (sqrt_out === expected) begin
                $display("PASS  in=%0d  out=%0d", x, sqrt_out);
            end else begin
                $display("FAIL  in=%0d  out=%0d  expected=%0d", x, sqrt_out, expected);
                errors = errors + 1;
            end
            @(posedge clk);
        end
    endtask

    integer i;
    reg [49:0] rnd;

    initial begin
        $dumpfile("sqrt.vcd");
        $dumpvars(0, tb_sqrt);

        errors        = 0;
        rst         = 1'b1;
        sqrt_in       = 50'd0;
        sqrt_in_valid = 1'b0;
        repeat (3) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // directed cases
        run_one(50'd0);
        run_one(50'd1);
        run_one(50'd2);
        run_one(50'd3);
        run_one(50'd4);
        run_one(50'd25);
        run_one(50'd26);
        run_one(50'd1224);
        run_one(50'd5764801);
        run_one(50'd678223072849);
        run_one(50'd551234052885952);   // D_inner from the optics formula
        run_one((50'd1 << 50) - 50'd1); // all ones, max input

        // randomized cases
        for (i = 0; i < 200; i = i + 1) begin
            rnd = {$random, $random};
            rnd = rnd & ((50'd1 << 50) - 50'd1);
            run_one(rnd);
        end

        if (errors == 0)
            $display("\n==== ALL TESTS PASSED ====");
        else
            $display("\n==== %0d TEST(S) FAILED ====", errors);
        $finish;
    end

    initial begin
        #2_000_000;
        $display("TIMEOUT");
        $finish;
    end

endmodule