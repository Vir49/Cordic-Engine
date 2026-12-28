`timescale 1ns/1ps
// Square root by hyperbolic vectoring. Valid input range: 0.04 <= a <= 3.4.
module cordic_sqrt #(
    parameter integer ITER  = 28,
    parameter integer GUARD = 4,
    // 2 (default): defined, saturating result even for flagged inputs.
    // 0: smaller; identical for every supported input (verify/sqrt_exhaustive.c)
    //    but root_o differs for some inputs while range_err_o is set.
    parameter integer HEADROOM = 2
) (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire signed [31:0] a_i,
    output wire signed [31:0] root_o,
    output reg                range_err_o,
    output wire               busy,
    output wire               done
);
    localparam signed [31:0] A_MIN = 32'sd10737418;
    localparam signed [31:0] A_MAX = 32'sd912680550;

    wire signed [31:0] unused_gain_k;
    wire signed [31:0] sqrt_c;
    wire signed [31:0] unused_y, unused_z;

    cordic_scale_constants #(.ITER(ITER)) u_constants (
        .gain_k(unused_gain_k), .sqrt_c(sqrt_c)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            range_err_o <= 1'b0;
        else if (start && !busy)
            range_err_o <= (a_i < A_MIN) || (a_i > A_MAX);
    end

    cordic_core #(.ITER(ITER), .GUARD(GUARD),
                  .HEADROOM(HEADROOM), .COORDS(3'b100), .MODES(2'b10)) u_core (
        .clk(clk), .rst_n(rst_n), .start(start), .mode_i(1'b1),
        .coord_i(2'b10), .x_i(a_i + sqrt_c), .y_i(a_i - sqrt_c),
        .z_i(32'sd0), .x_o(root_o), .y_o(unused_y), .z_o(unused_z),
        .busy(busy), .done(done)
    );
endmodule
