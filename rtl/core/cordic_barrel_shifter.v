`timescale 1ns/1ps
// Arithmetic right barrel shifter, largest stage first: after a large shift
// the upper bits are all sign copies, which lets later stages simplify.
module cordic_barrel_shifter #(
    parameter integer IW = 38
) (
    input  wire signed [IW-1:0] d_i,
    input  wire        [4:0]    shift,
    output wire signed [IW-1:0] d_o
);
    wire signed [IW-1:0] s16 = shift[4] ? (d_i >>> 16) : d_i;
    wire signed [IW-1:0] s8  = shift[3] ? (s16 >>> 8)  : s16;
    wire signed [IW-1:0] s4  = shift[2] ? (s8  >>> 4)  : s8;
    wire signed [IW-1:0] s2  = shift[1] ? (s4  >>> 2)  : s4;
    assign d_o = shift[0] ? (s2 >>> 1) : s2;
endmodule
