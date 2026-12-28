// Replays "a root" lines from the C model on the RTL with HEADROOM=0 and 2.
`timescale 1ns/1ps
module tb_sqrt_vectors;
    reg clk = 0; always #5 clk = ~clk;
    reg rst_n = 0, start = 0;
    reg [31:0] a, want;
    wire [31:0] r0, r2;
    wire d0, d2;
    integer f, n = 0, errs = 0;
    cordic_sqrt #(.HEADROOM(0)) u0 (.clk(clk), .rst_n(rst_n), .start(start), .a_i(a),
        .root_o(r0), .range_err_o(), .busy(), .done(d0));
    cordic_sqrt #(.HEADROOM(2)) u2 (.clk(clk), .rst_n(rst_n), .start(start), .a_i(a),
        .root_o(r2), .range_err_o(), .busy(), .done(d2));
    initial begin
        f = $fopen("build/v/sqrt_vectors.txt", "r");
        repeat (3) @(negedge clk); rst_n = 1;
        while ($fscanf(f, "%h %h\n", a, want) == 2) begin
            @(negedge clk); start = 1; @(negedge clk); start = 0;
            while (!d0) @(negedge clk);
            n = n + 1;
            if (r0 !== want || r2 !== want) errs = errs + 1;
        end
        $display("vectors=%0d mismatches=%0d", n, errs);
        if (errs == 0 && n == 20000) $display("MODEL CHECK: PASS"); else $display("MODEL CHECK: FAIL");
        $finish;
    end
endmodule
