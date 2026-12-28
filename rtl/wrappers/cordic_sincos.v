`timescale 1ns/1ps
// Sine/cosine wrapper. angle_i is signed Q3.28 radians in [-pi,+pi].
module cordic_sincos #(
    parameter integer ITER = 28
) (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire signed [31:0] angle_i,
    output wire signed [31:0] cos_o,
    output wire signed [31:0] sin_o,
    output wire               busy,
    output wire               done
);
    wire signed [31:0] gain_k;
    wire signed [31:0] unused_sqrt_c;
    wire signed [31:0] unused_z;

    cordic_scale_constants #(.ITER(ITER)) u_constants (
        .gain_k(gain_k), .sqrt_c(unused_sqrt_c)
    );

    // This wrapper has a bounded unit-vector datapath: its internal x/y
    // values remain within the signed Q3.28 output range, so no extra
    // integer headroom is required. The standalone engine keeps HEADROOM=2.
    cordic_engine #(.ITER(ITER), .HEADROOM(0), .MODES(2'b01)) u_cordic_engine (
        .clk(clk), .rst_n(rst_n), .start(start), .mode_i(1'b0),
        .x_i(gain_k), .y_i(32'sd0), .z_i(angle_i),
        .x_o(cos_o), .y_o(sin_o), .z_o(unused_z), .busy(busy), .done(done)
    );
endmodule
