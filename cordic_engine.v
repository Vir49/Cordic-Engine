// -----------------------------------------------------------------------------
// CORDIC iterative engine (Verilog-2001)
//
// Numeric format:
// x_i, y_i, x_o, y_o : signed Q3.28
// z_i, z_o : signed Q3.28 radians
//
// mode_i = 1'b0 : rotation mode
// mode_i = 1'b1 : vectoring mode
//
// IMPORTANT SCALING CONVENTION:
// The core does not contain a multiplier. Inputs x_i and y_i must already
// be multiplied by K = 0.6072529350088814 (for the selected iteration count).
// For a unit-circle sin/cos operation, use x_i = K in Q3.28 and y_i = 0.
// For vectoring, apply the same K pre-scaling to both input coordinates.
//
// The implementation includes quadrant pre-processing:
// - Rotation accepts angles in [-pi, +pi].
// - Vectoring accepts the full atan2 quadrant range [-pi, +pi].
//
// ITER may be selected from 1 to 28. The atan table is for Q3.28 radians.
// -----------------------------------------------------------------------------
module cordic_engine #(
 parameter integer ITER = 28
) (
 input wire clk,
 input wire rst_n,
 input wire start,
 input wire mode_i,
 input wire signed [31:0] x_i,
 input wire signed [31:0] y_i,
 input wire signed [31:0] z_i,
 output reg signed [31:0] x_o,
 output reg signed [31:0] y_o,
 output reg signed [31:0] z_o,
 output reg busy,
 output reg done
);
 localparam [1:0] ST_IDLE = 2'b00;
 localparam [1:0] ST_RUN = 2'b01;
 // Q3.28 constants (radians)
 localparam signed [31:0] PI_Q28 = 32'sh3243F6A9;
 localparam signed [31:0] HALF_PI_Q28 = 32'sh1921FB54;
 reg [1:0] state;
 reg mode_reg;
 reg [5:0] iter;
 reg signed [31:0] x_reg;
 reg signed [31:0] y_reg;
 reg signed [31:0] z_reg;
 reg signed [31:0] x_shift;
 reg signed [31:0] y_shift;
 reg signed [31:0] x_next;
 reg signed [31:0] y_next;
 reg signed [31:0] z_next;
 wire signed [31:0] atan_val;
 cordic_atan_lut u_atan_lut (
 .index (iter),
 .atan_val (atan_val)
 );
 // Combinational next-state datapath for one micro-rotation.
 always @* begin
 x_shift = x_reg >>> iter;
 y_shift = y_reg >>> iter;
 x_next = x_reg;
 y_next = y_reg;
 z_next = z_reg;
 if (mode_reg == 1'b0) begin
 // ROTATION MODE: drive z toward zero.
 if (z_reg >= 0) begin
 x_next = x_reg - y_shift;
 y_next = y_reg + x_shift;
 z_next = z_reg - atan_val;
 end else begin
 x_next = x_reg + y_shift;
 y_next = y_reg - x_shift;
 z_next = z_reg + atan_val;
end 
end else begin
 // VECTORING MODE: drive y toward zero.
 if (y_reg >= 0) begin
 x_next = x_reg + y_shift;
 y_next = y_reg - x_shift;
 z_next = z_reg + atan_val;
 end else begin
 x_next = x_reg - y_shift;
 y_next = y_reg + x_shift;
 z_next = z_reg - atan_val;
 end
 end
 end
 // Sequential controller and datapath registers.
 always @(posedge clk or negedge rst_n) begin
 if (!rst_n) begin
 state <= ST_IDLE;
 mode_reg <= 1'b0;
 iter <= 6'd0;
 x_reg <= 32'sd0;
 y_reg <= 32'sd0;
 z_reg <= 32'sd0;
 x_o <= 32'sd0;
 y_o <= 32'sd0;
 z_o <= 32'sd0;
 busy <= 1'b0;
 done <= 1'b0;
 end else begin
 done <= 1'b0; // done is a one-clock pulse
 case (state)
 ST_IDLE: begin
 busy <= 1'b0;
 if (start) begin
 mode_reg <= mode_i;
 iter <= 6'd0;
 // atan2(0,0) is undefined. Return zero magnitude and
 // zero angle directly instead of entering iterations.
 if ((mode_i == 1'b1) && (x_i == 0) && (y_i == 0)) begin
x_o <= 32'sd0;
 y_o <= 32'sd0;
 z_o <= 32'sd0;
 done <= 1'b1;
 busy <= 1'b0;
 state <= ST_IDLE;
 end else begin
 busy <= 1'b1;
 if (mode_i == 1'b0) begin
 // Rotation-mode quadrant reduction.
 // Input angle must be in [-pi, +pi].
 if (z_i > HALF_PI_Q28) begin
 x_reg <= -x_i;
 y_reg <= -y_i;
 z_reg <= z_i - PI_Q28;
 end else if (z_i < -HALF_PI_Q28) begin
 x_reg <= -x_i;
 y_reg <= -y_i;
 z_reg <= z_i + PI_Q28;
 end else begin
 x_reg <= x_i;
 y_reg <= y_i;
 z_reg <= z_i;
 end
 end else begin
 // Vectoring-mode quadrant reduction for atan2.
 // The iterative vectoring core converges for x >= 0.
 if (x_i < 0) begin
 x_reg <= -x_i;
 y_reg <= -y_i;
 if (y_i >= 0)
 z_reg <= PI_Q28;
 else
 z_reg <= -PI_Q28;
 end else begin
 x_reg <= x_i;
 y_reg <= y_i;
 z_reg <= 32'sd0;
 end
 end
 state <= ST_RUN;
 end // non-zero vector / normal rotation operation
 end
 end
 ST_RUN: begin
 x_reg <= x_next;
 y_reg <= y_next;
 z_reg <= z_next;
if (iter == ITER-1) begin
 x_o <= x_next;
 y_o <= y_next;
 z_o <= z_next;
 done <= 1'b1;
 busy <= 1'b0;
 state <= ST_IDLE;
 end else begin
 iter <= iter + 1'b1;
 end
 end
 default: begin
 state <= ST_IDLE;
 busy <= 1'b0;
 end
 endcase
 end
 end
endmodule