`timescale 1ns/1ps
// Guard-bit rounding and signed saturation for the three core outputs.
module cordic_output_stage #(
    parameter integer W = 32,
    parameter integer IW = W + 6,
    parameter integer GUARD = 4
) (
    input  wire signed [IW-1:0] x_i,
    input  wire signed [IW-1:0] y_i,
    input  wire signed [IW-GUARD-1:0] z_i,   // no guard bits
    output reg  signed [W-1:0]  x_o,
    output reg  signed [W-1:0]  y_o,
    output reg  signed [W-1:0]  z_o
);
    localparam integer RW = IW - GUARD;
    localparam integer ROUND_BIT = (GUARD > 0) ? (GUARD - 1) : 0;

    // A W-bit signed value fits iff every discarded upper bit equals the
    // retained sign bit. With HEADROOM=0 the loop is empty.
    function signed [W-1:0] sat;
        input signed [RW-1:0] v;
        reg overflow;
        integer k;
        begin
            overflow = 1'b0;
            for (k = W; k < RW; k = k + 1)
                if (v[k] != v[W-1])
                    overflow = 1'b1;
            if (overflow)
                sat = v[RW-1] ? {1'b1, {(W-1){1'b0}}} : {1'b0, {(W-1){1'b1}}};
            else
                sat = v[W-1:0];
        end
    endfunction

    function signed [W-1:0] trim;
        input signed [IW-1:0] value;
        reg signed [RW-1:0] rounded;
        begin
            // Rounding is performed in the retained-word width. This is
            // equivalent to (value + HALF_LSB) >>> GUARD, including wrap.
            if (GUARD == 0)
                rounded = $signed(value[IW-1:0]);
            else
                rounded = $signed(value[IW-1:GUARD]) +
                          {{(RW-1){1'b0}}, value[ROUND_BIT]};

            trim = sat(rounded);
        end
    endfunction

    always @* begin
        x_o = trim(x_i);
        y_o = trim(y_i);
        z_o = sat(z_i);
    end
endmodule
