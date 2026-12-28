`timescale 1ns/1ps
// Select a nonnegative Q*.28 CORDIC micro-rotation constant.
// Circular/hyperbolic constants need 28 bits; the linear value 1.0
// requires bit 28, so the shared result is 29 bits wide.
module cordic_step_lut (
    input  wire [1:0] coord,
    input  wire [4:0] shift,
    output reg  [28:0] step_val
);
    localparam [1:0] LINEAR     = 2'b01;
    localparam [1:0] HYPERBOLIC = 2'b10;
    localparam [28:0] ONE_Q28 = 29'h10000000;

    wire [27:0] atan_val;
    wire [27:0] atanh_val;
    wire [28:0] linear_val = ONE_Q28 >> shift;

    cordic_atan_lut u_atan_lut (
        .index    ({1'b0, shift}),
        .atan_val (atan_val)
    );

    cordic_atanh_lut u_atanh_lut (
        .index     (shift),
        .atanh_val (atanh_val)
    );

    always @* begin
        case (coord)
            LINEAR:     step_val = linear_val;
            HYPERBOLIC: step_val = {1'b0, atanh_val};
            default:    step_val = {1'b0, atan_val};
        endcase
    end
endmodule
