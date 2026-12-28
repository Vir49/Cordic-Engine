`timescale 1ns/1ps
module cordic_atan_lut (
 input wire [5:0] index,
 output reg [27:0] atan_val
);
 always @* begin
 case (index)
 0 : atan_val = 28'hC90FDAA;
 1 : atan_val = 28'h76B19C1;
 2 : atan_val = 28'h3EB6EBF;
 3 : atan_val = 28'h1FD5BAA;
 4 : atan_val = 28'h0FFAADE;
 5 : atan_val = 28'h07FF557;
 6 : atan_val = 28'h03FFEAB;
 7 : atan_val = 28'h01FFFD5;
 8 : atan_val = 28'h00FFFFB;
 9 : atan_val = 28'h007FFFF;
 10: atan_val = 28'h0040000;
 11: atan_val = 28'h0020000;
 12: atan_val = 28'h0010000;
 13: atan_val = 28'h0008000;
 14: atan_val = 28'h0004000;
 15: atan_val = 28'h0002000;
 16: atan_val = 28'h0001000;
 17: atan_val = 28'h0000800;
 18: atan_val = 28'h0000400;
 19: atan_val = 28'h0000200;
 20: atan_val = 28'h0000100;
 21: atan_val = 28'h0000080;
 22: atan_val = 28'h0000040;
 23: atan_val = 28'h0000020;
 24: atan_val = 28'h0000010;
 25: atan_val = 28'h0000008;
 26: atan_val = 28'h0000004;
 27: atan_val = 28'h0000002;
 default: atan_val = 28'd0;
 endcase
 end
endmodule