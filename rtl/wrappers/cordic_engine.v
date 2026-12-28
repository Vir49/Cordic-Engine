`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// Circular CORDIC with the original cordic_engine interface.
//
// mode_i = 0 : rotation,  mode_i = 1 : vectoring
// x, y, z    : signed Q3.28 (z in radians, [-pi, +pi])
// SCALING: as before, the caller pre-scales x_i and y_i by K = 0.6072529350.
// Use cordic_vector for raw inputs. GUARD = 0 gives the earlier bit results
// for all inputs that did not overflow.
// -----------------------------------------------------------------------------
module cordic_engine #(
    parameter integer ITER     = 28,
    parameter integer GUARD    = 4,
    parameter integer HEADROOM = 2,
    parameter [1:0]   MODES    = 2'b11    // bit0 rotation, bit1 vectoring
) (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire               mode_i,
    input  wire signed [31:0] x_i,
    input  wire signed [31:0] y_i,
    input  wire signed [31:0] z_i,
    output wire signed [31:0] x_o,
    output wire signed [31:0] y_o,
    output wire signed [31:0] z_o,
    output wire               busy,
    output wire               done
);
    cordic_core #(.ITER(ITER), .GUARD(GUARD), .HEADROOM(HEADROOM),
                  .COORDS(3'b001), .MODES(MODES)) u_core (
        .clk     (clk),
        .rst_n   (rst_n),
        .start   (start),
        .mode_i  (mode_i),
        .coord_i (2'b00),
        .x_i     (x_i),
        .y_i     (y_i),
        .z_i     (z_i),
        .x_o     (x_o),
        .y_o     (y_o),
        .z_o     (z_o),
        .busy    (busy),
        .done    (done)
    );
endmodule
