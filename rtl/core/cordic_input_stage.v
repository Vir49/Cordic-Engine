`timescale 1ns/1ps
// Input extension and circular 180-degree quadrant correction.
module cordic_input_stage #(
    parameter integer W  = 32,
    parameter integer IW = W + 6
) (
    input  wire                   mode_i,
    input  wire [1:0]             coord_i,
    input  wire signed [W-1:0]    x_i,
    input  wire signed [W-1:0]    y_i,
    input  wire signed [W-1:0]    z_i,
    output wire signed [IW-1:0]   x_start,
    output wire signed [IW-1:0]   y_start,
    output wire signed [IW-1:0]   z_start,
    output wire                  zero_vector
);
    localparam [1:0] CIRCULAR = 2'b00;
    localparam signed [31:0] PI_Q28      = 32'sh3243F6A9;
    localparam signed [31:0] NEG_PI_Q28  = -PI_Q28;
    localparam signed [31:0] HALF_PI_Q28 = 32'sh1921FB54;

    wire signed [IW-1:0] x_w  = x_i;
    wire signed [IW-1:0] y_w  = y_i;
    wire signed [IW-1:0] z_w  = z_i;
    // |z| > pi/2 with one comparator: fold negative z with XOR, so that
    // z > H becomes z >= H+1 and z < -H becomes ~z >= H. H is even, hence
    // H+1 and H differ only in bit 0, which is the inverted sign.
    localparam integer CW = (W > 32) ? W : 32;
    wire signed [CW-1:0] z_cmp = z_i;
    wire          z_neg  = z_i[W-1];
    wire [CW-1:0] z_fold = z_cmp ^ {CW{z_neg}};
    wire [CW-1:0] limit  = {{(CW-31){1'b0}}, HALF_PI_Q28[30:1], ~z_neg};
    wire rot_flip = (coord_i == CIRCULAR) && !mode_i && (z_fold >= limit);
    wire vec_flip = (coord_i == CIRCULAR) && mode_i && x_i[W-1];
    wire flip     = rot_flip | vec_flip;
    wire minus_pi = vec_flip ? y_i[W-1] : ~z_i[W-1];

    // Select between two compile-time constants instead of building a
    // full-width conditional two's-complement negator for +/-pi.
    wire signed [31:0] pi_adjust32 = minus_pi ? NEG_PI_Q28 : PI_Q28;
    wire signed [IW-1:0] pi_adjust = pi_adjust32;
    wire signed [IW-1:0] turn_angle = flip ? pi_adjust : {IW{1'b0}};

    wire signed [IW-1:0] x_cond = x_w ^ {IW{flip}};
    wire signed [IW-1:0] y_cond = y_w ^ {IW{flip}};
    assign x_start = x_cond + {{(IW-1){1'b0}}, flip};
    assign y_start = y_cond + {{(IW-1){1'b0}}, flip};
    assign z_start = ((mode_i && (coord_i == CIRCULAR)) ? {IW{1'b0}} : z_w)
                     + turn_angle;
    assign zero_vector = mode_i && (x_i == {W{1'b0}}) &&
                                  (y_i == {W{1'b0}});
endmodule
