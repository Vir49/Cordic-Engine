
`timescale 1ns/1ps

module tb_cordic_sincos;

    // ------------------------------------------------
    // Signal declarations
    // ------------------------------------------------

    reg clk; 
    reg rst_n;
    reg start;
    reg signed [31:0] angle_i;

    wire signed [31:0] cos_o;
    wire signed [31:0] sin_o;
    wire busy;
    wire done;

    // ------------------------------------------------
    // Q3.28 angle constants (radians)
    // ------------------------------------------------

    localparam signed [31:0] Q28_PI   = 32'sh3243F6A9;
    localparam signed [31:0] Q28_PI_2 = 32'sh1921FB54;
	 localparam signed [31:0] Q28_PI_4 = 32'sd210828714;
    localparam signed [31:0] Q28_PI_6 = 32'sd140552476;

    // ------------------------------------------------
    // DUT: CORDIC Sine-Cosine Engine
    // ------------------------------------------------

    cordic_sincos #(
        .ITER(28)
    ) dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .start   (start),
        .angle_i (angle_i),
        .cos_o   (cos_o),
        .sin_o   (sin_o),
        .busy    (busy),
        .done    (done)
    );

    // ------------------------------------------------
    // Clock generation: 10 ns period
    // ------------------------------------------------

    always #5 clk = ~clk;

    // ------------------------------------------------
    // Task: Apply an angle and display the results
    // ------------------------------------------------

    task run_angle;

        input signed [31:0] angle;
        input [160*8-1:0] label;

        begin

            // Apply input at negative clock edge
            @(negedge clk);
            angle_i = angle;
            start   = 1'b1;

            // Generate one-cycle start pulse
            @(negedge clk);
            start = 1'b0;

            // Wait until CORDIC completes computation
            wait(done == 1'b1);

            // Display results in decimal and fixed-point format
            $display(
                "%0s : angle=%0f rad, cos=%0f, sin=%0f (Q3.28 raw cos=%0d sin=%0d)",
                label,
                $itor(angle_i) / 268435456.0,
                $itor(cos_o) / 268435456.0,
                $itor(sin_o) / 268435456.0,
                cos_o,
                sin_o
            );

            @(negedge clk);

        end

    endtask

    // ------------------------------------------------
    // Main test sequence
    // ------------------------------------------------

    initial begin

        // Initialize signals
        clk     = 1'b0;
        rst_n   = 1'b0;
        start   = 1'b0;
        angle_i = 32'sd0;

        // Apply reset
        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // --------------------------------------------
        // Test 1: 0 degrees
        // --------------------------------------------

        run_angle(32'sd0, "0 degrees");

        // --------------------------------------------
        // Test 2: 30 degrees
        // --------------------------------------------

        run_angle(Q28_PI_6, "30 degrees");
		  
		  
		  // Test: 45 degrees
		  run_angle(Q28_PI_4, "45 degrees");

        // --------------------------------------------
        // Test 3: 90 degrees
        // --------------------------------------------

        run_angle(Q28_PI_2, "90 degrees");

        // --------------------------------------------
        // Test 4: -30 degrees
        // --------------------------------------------

        run_angle(-Q28_PI_6, "-30 degrees");

        // --------------------------------------------
        // Test 5: 180 degrees
        // --------------------------------------------

        run_angle(Q28_PI, "180 degrees");

        // --------------------------------------------
        // End simulation
        // --------------------------------------------

        $display("------------------------------------------");
        $display("CORDIC SINE/COSINE TEST COMPLETED");
        $display("------------------------------------------");
		  
		  $finish;

    end

endmodule
