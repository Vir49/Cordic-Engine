`timescale 1ns/1ps
// Nonnegative atanh(2^-index) Q3.28 constants, index 1..27.
module cordic_atanh_lut (
    input  wire [4:0]         index,
    output reg  [27:0] atanh_val
);
    always @* begin
        case (index)
            5'd1   : atanh_val = 28'h8C9F53D;
            5'd2   : atanh_val = 28'h4162BBF;
            5'd3   : atanh_val = 28'h202B124;
            5'd4   : atanh_val = 28'h1005589;
            5'd5   : atanh_val = 28'h0800AAC;
            5'd6   : atanh_val = 28'h0400155;
            5'd7   : atanh_val = 28'h020002B;
            5'd8   : atanh_val = 28'h0100005;
            5'd9   : atanh_val = 28'h0080001;
            5'd10  : atanh_val = 28'h0040000;
            5'd11  : atanh_val = 28'h0020000;
            5'd12  : atanh_val = 28'h0010000;
            5'd13  : atanh_val = 28'h0008000;
            5'd14  : atanh_val = 28'h0004000;
            5'd15  : atanh_val = 28'h0002000;
            5'd16  : atanh_val = 28'h0001000;
            5'd17  : atanh_val = 28'h0000800;
            5'd18  : atanh_val = 28'h0000400;
            5'd19  : atanh_val = 28'h0000200;
            5'd20  : atanh_val = 28'h0000100;
            5'd21  : atanh_val = 28'h0000080;
            5'd22  : atanh_val = 28'h0000040;
            5'd23  : atanh_val = 28'h0000020;
            5'd24  : atanh_val = 28'h0000010;
            5'd25  : atanh_val = 28'h0000008;
            5'd26  : atanh_val = 28'h0000004;
            5'd27  : atanh_val = 28'h0000002;
            default: atanh_val = 28'd0;
        endcase
    end
endmodule
