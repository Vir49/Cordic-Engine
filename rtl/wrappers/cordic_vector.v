`timescale 1ns/1ps
// Raw x,y to magnitude and atan2. Uses circular vectoring followed by a
// linear scaling pass so the magnitude is corrected without a multiplier.
module cordic_vector #(
    parameter integer ITER  = 28,
    parameter integer GUARD = 4
) (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire signed [31:0] x_i,
    input  wire signed [31:0] y_i,
    output wire        [31:0] mag_o,
    output wire signed [31:0] phase_o,
    output wire               busy,
    output wire               done
);
    wire signed [31:0] gain_k;
    wire signed [31:0] unused_sqrt_c;
    wire signed [33:0] K_W = gain_k;

    wire active_start;
    reg  active;
    reg  second;
    wire core_busy, core_done;
    wire signed [33:0] core_x, core_y, core_z;
    wire signed [33:0] x_w = x_i;
    wire signed [33:0] y_w = y_i;

    wire turn = active & core_done & ~second;
    assign done = active & core_done & second;
    assign busy = active & ~done;
    assign active_start = start & ~busy;
    assign mag_o = core_y[31:0];
    // The linear pass does not write z_o, so it still holds the phase.
    assign phase_o = core_z[31:0];

    cordic_scale_constants #(.ITER(ITER)) u_constants (
        .gain_k(gain_k), .sqrt_c(unused_sqrt_c)
    );

    // Inputs are sign-extended Q3.28 values. Even at the full input range,
    // the circular vectoring x magnitude is bounded by (sqrt(2)*8)/K < 19,
    // and the subsequent linear correction remains below 32. W=34 therefore
    // provides sufficient signed range without additional HEADROOM bits.
    cordic_core #(.ITER(ITER), .W(34), .GUARD(GUARD), .HEADROOM(0), .Z_KEEP_LINEAR(1),
                  .COORDS(3'b011)) u_core (
        .clk(clk), .rst_n(rst_n), .start(active_start | turn),
        .mode_i(~turn), .coord_i(turn ? 2'b01 : 2'b00),
        .x_i(turn ? core_x : x_w),
        .y_i(turn ? 34'sd0 : y_w),
        .z_i(turn ? K_W : 34'sd0),
        .x_o(core_x), .y_o(core_y), .z_o(core_z),
        .busy(core_busy), .done(core_done)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            active  <= 1'b0;
            second  <= 1'b0;
        end else begin
            if (active_start) begin
                active <= 1'b1;
                second <= 1'b0;
            end else if (done) begin
                active <= 1'b0;
                second <= 1'b0;
            end else if (turn) begin
                second <= 1'b1;
            end
        end
    end
endmodule
