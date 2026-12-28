`timescale 1ns/1ps
module tb_cordic_vectoring;
 reg clk;
 reg rst_n;
 reg start;
 reg mode_i;
 reg signed [31:0] x_i;
 reg signed [31:0] y_i;
 reg signed [31:0] z_i;
 wire signed [31:0] x_o;
 wire signed [31:0] y_o;
 wire signed [31:0] z_o;
 wire busy;
 wire done;
 localparam signed [31:0] K_Q28 = 32'sd163008219;
 reg signed [63:0] product_x;
 reg signed [63:0] product_y;
 cordic_engine #(.ITER(28)) dut (
 .clk(clk), .rst_n(rst_n), .start(start), .mode_i(mode_i),
 .x_i(x_i), .y_i(y_i), .z_i(z_i),
 .x_o(x_o), .y_o(y_o), .z_o(z_o), .busy(busy), .done(done)
 );
 always #5 clk = ~clk;
 task run_vector;
 input signed [31:0] x_raw;
 input signed [31:0] y_raw;
 begin
 @(negedge clk);
 // Pre-scale the input coordinates by the CORDIC gain K.
 product_x = $signed({{32{x_raw[31]}}, x_raw}) *
 $signed({{32{K_Q28[31]}}, K_Q28});
 product_y = $signed({{32{y_raw[31]}}, y_raw}) *
 $signed({{32{K_Q28[31]}}, K_Q28});
 x_i = product_x >>> 28;
 y_i = product_y >>> 28;
 z_i = 32'sd0;
 mode_i = 1'b1;
 start = 1'b1;
 @(negedge clk);
 start = 1'b0;
 wait(done == 1'b1);
 $display("vector (%0f,%0f): magnitude=%0f, atan2=%0f rad, residual_y=%0f",
 $itor(x_raw)/268435456.0,
 $itor(y_raw)/268435456.0,
 $itor(x_o)/268435456.0,
 $itor(z_o)/268435456.0,
 $itor(y_o)/268435456.0);
 @(negedge clk);
 end
 endtask
 initial begin
 clk = 1'b0;
 rst_n = 1'b0;
 start = 1'b0;
 mode_i = 1'b1;
 x_i = 0;
 y_i = 0;
 z_i = 0;
 product_x = 0;
 product_y = 0;
 repeat (4) @(negedge clk);
 rst_n = 1'b1;
 // Examples: (3,4), (1,1), (-1,1), (-1,-1)
 run_vector(32'sd805306368, 32'sd1073741824);
 run_vector(32'sd268435456, 32'sd268435456);
 run_vector(-32'sd268435456, 32'sd268435456);
 run_vector(-32'sd268435456, -32'sd268435456);
 $display("CORDIC vectoring test completed.");
 $finish;
 end
endmodule