`timescale 1ns/1ps
// Shared iteration-dependent constants used by sin/cos, vector magnitude and sqrt.
module cordic_scale_constants #(
    parameter integer ITER = 28
) (
    output wire signed [31:0] gain_k,
    output wire signed [31:0] sqrt_c
);
    function signed [31:0] gain_value;
        input integer n;
        begin
            case (n)
             1: gain_value = 32'sd189812531;
             2: gain_value = 32'sd169773489;
             3: gain_value = 32'sd164704477;
             4: gain_value = 32'sd163432609;
             5: gain_value = 32'sd163114337;
             6: gain_value = 32'sd163034749;
             7: gain_value = 32'sd163014851;
             8: gain_value = 32'sd163009877;
             9: gain_value = 32'sd163008633;
            10: gain_value = 32'sd163008322;
            11: gain_value = 32'sd163008244;
            12: gain_value = 32'sd163008225;
            13: gain_value = 32'sd163008220;
            default: gain_value = 32'sd163008219;
            endcase
        end
    endfunction

    function signed [31:0] sqrt_value;
        input integer n;
        begin
            case (n)
             1: sqrt_value = 32'sd89478485;
             2: sqrt_value = 32'sd95443718;
             3: sqrt_value = 32'sd96958697;
             4: sqrt_value = 32'sd97338928;
             5: sqrt_value = 32'sd97720649;
             6: sqrt_value = 32'sd97816172;
             7: sqrt_value = 32'sd97840059;
             8: sqrt_value = 32'sd97846031;
             9: sqrt_value = 32'sd97847524;
            10: sqrt_value = 32'sd97847897;
            11: sqrt_value = 32'sd97847991;
            12: sqrt_value = 32'sd97848014;
            13: sqrt_value = 32'sd97848020;
            default: sqrt_value = 32'sd97848023;
            endcase
        end
    endfunction

    assign gain_k = gain_value(ITER);
    assign sqrt_c = sqrt_value(ITER);
endmodule
