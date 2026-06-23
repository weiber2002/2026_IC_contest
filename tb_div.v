`timescale 1ns/1ps
module tb_divider_optics;

    reg         clk, rst_n;
    reg  [93:0] div_abc;
    reg  [45:0] div_d;
    reg         div_in_valid;
    wire [15:0] div_out;
    wire        div_out_valid;

    integer errors;

    divider_optics dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .div_abc       (div_abc),
        .div_d         (div_d),
        .div_in_valid  (div_in_valid),
        .div_out       (div_out),
        .div_out_valid (div_out_valid)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // reference: floor(ABC / (2^31 * D)) low 16 bits
    // ABC up to 92b, (2^31 * D) up to 77b -> use 128-bit regs (no truncation)
    function [15:0] ref_div;
        input [93:0]  abc;
        input [45:0]  d;
        reg   [127:0] num, den, q;
        begin
            if (d == 0) begin
                ref_div = 16'hFFFF;
            end else begin
                num     = {36'd0, abc};            // 128-bit
                den     = ({82'd0, d}) << 31;      // 2^31 * D
                q       = num / den;
                ref_div = q[15:0];
            end
        end
    endfunction

    task run_one;
        input [93:0] abc;
        input [45:0] d;
        reg   [15:0] expected;
        begin
            @(posedge clk);
            div_abc      <= abc;
            div_d        <= d;
            div_in_valid <= 1'b1;
            @(posedge clk);
            div_in_valid <= 1'b0;
            div_abc      <= 94'd0;
            div_d        <= 46'd0;

            wait (div_out_valid == 1'b1);
            #1;
            expected = ref_div(abc, d);
            if (div_out === expected) begin
                $display("PASS  abc=%0d d=%0d  out=%0d (%f)", abc, d, div_out, div_out/4096.0);
            end else begin
                $display("FAIL  abc=%0d d=%0d  out=%0d expected=%0d", abc, d, div_out, expected);
                errors = errors + 1;
            end
            @(posedge clk);
        end
    endtask

    integer i;
    reg [21:0] rA;
    reg [25:0] rB;
    reg [45:0] rC;
    reg [45:0] rD;
    reg [93:0] rABC;

    initial begin
        $dumpfile("divider_optics.vcd");
        $dumpvars(0, tb_divider_optics);

        errors       = 0;
        rst_n        = 1'b0;
        div_abc      = 94'd0;
        div_d        = 46'd0;
        div_in_valid = 1'b0;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // directed sanity. Output = Q4.12 of real value ABC/(2^43*D).
        run_one(94'd0, 46'd123);                       // value 0       -> code 0
        // ABC = 2^43 * D  => value = 1.0  => Q4.12 code 4096
        run_one((94'd1 << 43) * 46'd7, 46'd7);         // value 1.0     -> code 4096
        // ABC = 2^42 * D  => value = 0.5  => Q4.12 code 2048
        run_one((94'd1 << 42) * 46'd7, 46'd7);         // value 0.5     -> code 2048
        // ABC = 2^43 * D * 11 + ...  => value ~ 11.0 (uses integer bits)
        run_one((94'd1 << 43) * 46'd3 * 94'd11, 46'd3);// value 11.0    -> code 45056

        // randomized full-range
        for (i = 0; i < 300; i = i + 1) begin
            rA   = $random;
            rB   = $random;
            rC   = {$random, $random};
            rD   = {$random, $random};
            if (rD == 0) rD = 46'd1;
            rABC = rA * rB * rC;
            run_one(rABC, rD);
        end

        if (errors == 0)
            $display("\n==== ALL TESTS PASSED ====");
        else
            $display("\n==== %0d TEST(S) FAILED ====", errors);
        $finish;
    end

    initial begin
        #5_000_000;
        $display("TIMEOUT");
        $finish;
    end

endmodule