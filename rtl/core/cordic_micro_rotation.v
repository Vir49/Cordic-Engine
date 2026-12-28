`timescale 1ns/1ps
// One CORDIC micro-iteration: two arithmetic shifters and three add/sub units.
// Subtraction is expressed as A + (~B) + 1 to share each add/sub datapath.
module cordic_micro_rotation #(
    parameter integer IW = 38,
    parameter integer ZW = 34,
    parameter integer GUARD = 4   // retained for interface clarity
) (
    input  wire signed [IW-1:0] x_reg,
    input  wire signed [IW-1:0] y_reg,
    input  wire signed [ZW-1:0] z_reg,
    input  wire                 vectoring,
    input  wire [1:0]           coord,
    input  wire [4:0]           shift,
    input  wire        [28:0]   step_val,
    output wire signed [IW-1:0] x_next,
    output wire signed [IW-1:0] y_next,
    output wire signed [ZW-1:0] z_next
);
    localparam [1:0] LINEAR = 2'b01;

    // LUT constants are nonnegative and at most 2^28. Zero extension
    // avoids carrying unused sign/upper bits through the Z datapath.
    wire [ZW-1:0] step_ext = {{(ZW-29){1'b0}}, step_val};
    wire signed [IW-1:0] x_sh, y_sh;
    cordic_barrel_shifter #(.IW(IW)) u_shift_x (.d_i(x_reg), .shift(shift), .d_o(x_sh));
    cordic_barrel_shifter #(.IW(IW)) u_shift_y (.d_i(y_reg), .shift(shift), .d_o(y_sh));

    wire d     = vectoring ? y_reg[IW-1] : ~z_reg[ZW-1];
    wire x_sub = d ^ (coord == 2'b10);

    wire signed [IW-1:0] x_operand = y_sh     ^ {IW{x_sub}};
    wire signed [IW-1:0] y_operand = x_sh     ^ {IW{~d}};
    wire signed [ZW-1:0] z_operand = step_ext ^ {ZW{d}};

    wire signed [IW-1:0] x_sum =
        x_reg + x_operand + {{(IW-1){1'b0}}, x_sub};
    wire signed [IW-1:0] y_sum =
        y_reg + y_operand + {{(IW-1){1'b0}}, ~d};
    wire signed [ZW-1:0] z_sum =
        z_reg + z_operand + {{(ZW-1){1'b0}}, d};

    assign x_next = (coord == LINEAR) ? x_reg : x_sum;
    assign y_next = y_sum;
    assign z_next = z_sum;
endmodule
