`timescale 1ns/1ps
// Unified iterative CORDIC core (Verilog-2001).
// mode_i: 0=rotation, 1=vectoring. coord_i: 00=circular, 01=linear,
// 10=hyperbolic. Inputs/outputs use signed Q3.28 (or W-bit signed format).
// HEADROOM defaults to 2 for a general-purpose saturating datapath. Specialized
// wrappers may reduce it when their numerical input range is bounded.
module cordic_core #(
    parameter integer ITER  = 28,
    parameter integer W         = 32,
    parameter integer GUARD     = 4,
    parameter integer HEADROOM  = 2,
    parameter integer Z_KEEP_LINEAR = 0,
    parameter [2:0]   COORDS    = 3'b111,
    parameter [1:0]   MODES     = 2'b11
) (
    input  wire                clk,
    input  wire                rst_n,
    input  wire                start,
    input  wire                mode_i,
    input  wire [1:0]          coord_i,
    input  wire [W-1:0] x_i,
    input  wire [W-1:0] y_i,
    input  wire [W-1:0] z_i,
    output reg  [W-1:0] x_o,
    output reg  [W-1:0] y_o,
    output reg  [W-1:0] z_o,
    output wire                busy,
    output wire                done
);
    // X/Y need GUARD fraction bits because they are shifted.  Z is only ever
    // added to constants that are multiples of 2^GUARD, so it carries none.
    localparam integer ZW = W + HEADROOM;
    localparam integer IW = ZW + GUARD;

    localparam [1:0] LINEAR = 2'b01;

    wire vectoring;
    wire [1:0] coord;
    wire [4:0] shift;
    wire load, zero_accept, iterate, last_step;
    wire zero_vector;
    // Low only for a zero-vector start. Rotation-only builds have none.
    wire keep = busy | (MODES == 2'b01);

    wire signed [ZW-1:0] x_start, y_start, z_start;
    reg  signed [IW-1:0] x_reg, y_reg;
    reg  signed [ZW-1:0] z_reg;
    wire        [28:0] step_val;
    wire signed [IW-1:0] x_next, y_next;
    wire signed [ZW-1:0] z_next;
    wire signed [W-1:0] x_trim, y_trim, z_trim;

    cordic_input_stage #(.W(W), .IW(ZW)) u_input_stage (
        .mode_i      (mode_i),
        .coord_i     (coord_i),
        .x_i         (x_i),
        .y_i         (y_i),
        .z_i         (z_i),
        .x_start     (x_start),
        .y_start     (y_start),
        .z_start     (z_start),
        .zero_vector (zero_vector)
    );

    cordic_controller #(.ITER(ITER), .COORDS(COORDS), .MODES(MODES)) u_controller (
        .clk          (clk),
        .rst_n        (rst_n),
        .start        (start),
        .mode_i       (mode_i),
        .coord_i      (coord_i),
        .zero_vector  (zero_vector),
        .busy         (busy),
        .done         (done),
        .vectoring    (vectoring),
        .coord        (coord),
        .shift        (shift),
        .load         (load),
        .zero_accept  (zero_accept),
        .iterate      (iterate),
        .last_step    (last_step)
    );

    cordic_step_lut u_step_lut (
        .coord    (coord),
        .shift    (shift),
        .step_val (step_val)
    );

    cordic_micro_rotation #(.IW(IW), .ZW(ZW), .GUARD(GUARD)) u_micro_rotation (
        .x_reg     (x_reg),
        .y_reg     (y_reg),
        .z_reg     (z_reg),
        .vectoring (vectoring),
        .coord     (coord),
        .shift     (shift),
        .step_val  (step_val),
        .x_next    (x_next),
        .y_next    (y_next),
        .z_next    (z_next)
    );

    cordic_output_stage #(.W(W), .IW(IW), .GUARD(GUARD)) u_output_stage (
        .x_i (x_next), .y_i (y_next), .z_i (z_next),
        .x_o (x_trim), .y_o (y_trim), .z_o (z_trim)
    );

    // Datapath registers and output holding registers.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_reg <= {IW{1'b0}};
            y_reg <= {IW{1'b0}};
            z_reg <= {ZW{1'b0}};
            x_o   <= {W{1'b0}};
            y_o   <= {W{1'b0}};
            z_o   <= {W{1'b0}};
        end else begin
            if (load) begin
                x_reg <= x_start <<< GUARD;
                y_reg <= y_start <<< GUARD;
                z_reg <= z_start;
            end else if (iterate) begin
                x_reg <= x_next;
                y_reg <= y_next;
                z_reg <= z_next;
            end

            // zero_accept occurs only when idle and last_step only when
            // busy, so gating with busy clears the outputs for a zero vector.
            if (zero_accept || last_step) begin
                x_o <= x_trim & {W{keep}};
                y_o <= y_trim & {W{keep}};
            end
            // zero_accept must be tested first: coord still holds the
            // previous operation's value on a zero-vector start.
            if (zero_accept || (last_step &&
                                (Z_KEEP_LINEAR == 0 || coord != LINEAR)))
                z_o <= z_trim & {W{keep}};
        end
    end
endmodule
