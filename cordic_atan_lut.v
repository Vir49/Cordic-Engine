module cordic_atan_lut (
 input wire [5:0] index,
 output reg signed [31:0] atan_val
);
 always @* begin
 case (index)
 0: atan_val = 32'sh0C90FDAA;
 1: atan_val = 32'sh076B19C1;
 2: atan_val = 32'sh03EB6EBF;
 3: atan_val = 32'sh01FD5BAA;
 4: atan_val = 32'sh00FFAADE;
 5: atan_val = 32'sh007FF557;
 6: atan_val = 32'sh003FFEAB;
 7: atan_val = 32'sh001FFFD5;
 8: atan_val = 32'sh000FFFFB;
 9: atan_val = 32'sh0007FFFF;
 10: atan_val = 32'sh00040000;
 11: atan_val = 32'sh00020000;
 12: atan_val = 32'sh00010000;
 13: atan_val = 32'sh00008000;
 14: atan_val = 32'sh00004000;
 15: atan_val = 32'sh00002000;
 16: atan_val = 32'sh00001000;
 17: atan_val = 32'sh00000800;
 18: atan_val = 32'sh00000400;
 19: atan_val = 32'sh00000200;
 20: atan_val = 32'sh00000100;
 21: atan_val = 32'sh00000080;
 22: atan_val = 32'sh00000040;
 23: atan_val = 32'sh00000020;
 24: atan_val = 32'sh00000010;
 25: atan_val = 32'sh00000008;
 26: atan_val = 32'sh00000004;
 27: atan_val = 32'sh00000002;
 default: atan_val = 32'sd0;
 endcase
 end
endmodule