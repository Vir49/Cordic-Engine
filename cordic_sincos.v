// -----------------------------------------------------------------------------
// Simple sine/cosine wrapper around cordic_engine.
// Input angle is signed Q3.28 radians and must be within [-pi, +pi].
// Outputs are signed Q3.28: cos(angle) and sin(angle).
// -----------------------------------------------------------------------------
module cordic_sincos #(
 parameter integer ITER = 28
) (
 input wire clk,
 input wire rst_n,
 input wire start,
 input wire signed [31:0] angle_i,
 output wire signed [31:0] cos_o,
 output wire signed [31:0] sin_o,
 output wire busy,
 output wire done
);
 // K(N) = product(i=0..N-1) 1/sqrt(1 + 2^(-2i)), rounded to Q3.28.
 // Keeping this small table makes the wrapper correct for ITER=1..28.
 function signed [31:0] cordic_k_q28;
 input integer n;
 begin
 case (n)
 1: cordic_k_q28 = 32'sd189812531;
 2: cordic_k_q28 = 32'sd169773489;
 3: cordic_k_q28 = 32'sd164704477;
 4: cordic_k_q28 = 32'sd163432609;
 5: cordic_k_q28 = 32'sd163114337;
 6: cordic_k_q28 = 32'sd163034749;
 7: cordic_k_q28 = 32'sd163014851;
 8: cordic_k_q28 = 32'sd163009877;
 9: cordic_k_q28 = 32'sd163008633;
 10: cordic_k_q28 = 32'sd163008322;
 11: cordic_k_q28 = 32'sd163008244;
 12: cordic_k_q28 = 32'sd163008225;
 13: cordic_k_q28 = 32'sd163008220;
 default: cordic_k_q28 = 32'sd163008219;
 endcase
 end
 endfunction
 localparam signed [31:0] K_Q28 = cordic_k_q28(ITER);
 wire signed [31:0] unused_z;
 cordic_engine #(.ITER(ITER)) u_cordic_engine (
 .clk (clk),
 .rst_n (rst_n),
 .start (start),
 .mode_i (1'b0),
 .x_i (K_Q28),
 .y_i (32'sd0),
 .z_i (angle_i),
 .x_o (cos_o),
 .y_o (sin_o),
 .z_o (unused_z),
 .busy (busy),
 .done (done)
 );
endmodule