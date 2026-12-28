`timescale 1ns/1ps
// Iteration controller for the unified CORDIC datapath.
// Owns operation configuration, iteration count, shift index and handshake.
module cordic_controller #(
    parameter integer ITER = 28,
    parameter [2:0]   COORDS = 3'b111,   // bit0 circular, bit1 linear, bit2 hyperbolic
    parameter [1:0]   MODES  = 2'b11     // bit0 rotation,  bit1 vectoring
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start,
    input  wire       mode_i,
    input  wire [1:0] coord_i,
    input  wire       zero_vector,
    output reg        busy,
    output reg        done,
    output wire       vectoring,
    output wire [1:0] coord,
    output wire [4:0] shift,
    output wire       load,
    output wire       zero_accept,
    output wire       iterate,
    output wire       last_step
);
    localparam [1:0] HYPERBOLIC = 2'b10;

    reg [4:0] count;
    reg       vectoring_q;
    reg [1:0] coord_q;

    // A wrapper that uses a subset of the modes states it here, so synthesis
    // removes the registers and datapath logic of the unused ones.
    assign vectoring = (MODES == 2'b01) ? 1'b0 :
                       (MODES == 2'b10) ? 1'b1 : vectoring_q;
    assign coord = (COORDS == 3'b001) ? 2'b00 :
                   (COORDS == 3'b100) ? 2'b10 :
                   (COORDS == 3'b011) ? {1'b0, coord_q[0]} : coord_q;

    // Derive the micro-rotation index from the iteration count.  This
    // reproduces the hyperbolic sequence 1,2,3,4,4,5,...,13,13,14,...
    // without a separate shift register or repeat flag.
    wire [4:0] count_inc = count + 5'd1;
    wire [4:0] count_dec = count - 5'd1;
    assign shift = (coord != HYPERBOLIC) ? count :
                   (count < 5'd4)  ? count_inc :
                   (count < 5'd14) ? count : count_dec;

    assign load         = !busy && start && !zero_vector;
    assign zero_accept  = !busy && start &&  zero_vector;
    assign iterate      = busy;
    assign last_step    = busy && (count == ITER-1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vectoring_q <= 1'b0;
            coord_q     <= 2'b00;
            count     <= 5'd0;
            busy      <= 1'b0;
            done      <= 1'b0;
        end else begin
            done <= 1'b0;
            if (!busy) begin
                if (start) begin
                    if (zero_vector) begin
                        done <= 1'b1;
                    end else begin
                        vectoring_q <= mode_i;
                        coord_q     <= coord_i;
                        count     <= 5'd0;
                        busy      <= 1'b1;
                    end
                end
            end else if (last_step) begin
                busy <= 1'b0;
                done <= 1'b1;
            end else begin
                count <= count_inc;
            end
        end
    end
endmodule
