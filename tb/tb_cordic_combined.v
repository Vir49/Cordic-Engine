// All CORDIC tests in one file: every module and operation at ITER 8, 16, 28,
// with printed critical values and a random sweep. Top module: tb_cordic_all.
// Uses $sin, $atan2, etc., so compile WITHOUT -vlog01compat.
`timescale 1ns/1ps
module tb_cordic_combined #(
    parameter integer ITER = 28
);

    localparam real ONE = 268435456.0;
    localparam real PI  = 3.14159265358979323846;

    reg clk, rst_n;
    reg go, finished;                      // controlled by tb_cordic_all
    reg verbose;                           // print critical cases
    always #5 clk = ~clk;

    reg start_c, start_s, start_v, start_q;
    reg mode;
    reg [1:0] coord;
    reg signed [31:0] x, y, z, angle, vx, vy, a;

    wire signed [31:0] xo, yo, zo, cos_o, sin_o, phase, root;
    wire [31:0] mag;
    wire busy_c, done_c, busy_s, done_s, busy_v, done_v, busy_q, done_q, range_err;

    cordic_core #(.ITER(ITER)) u_core (
        .clk(clk), .rst_n(rst_n), .start(start_c), .mode_i(mode), .coord_i(coord),
        .x_i(x), .y_i(y), .z_i(z), .x_o(xo), .y_o(yo), .z_o(zo),
        .busy(busy_c), .done(done_c));
    reg start_e, mode_e;
    reg signed [31:0] ex, ey, ez;
    wire signed [31:0] exo, eyo, ezo;
    wire busy_e, done_e;
    cordic_engine #(.ITER(ITER)) u_engine (
        .clk(clk), .rst_n(rst_n), .start(start_e), .mode_i(mode_e),
        .x_i(ex), .y_i(ey), .z_i(ez), .x_o(exo), .y_o(eyo), .z_o(ezo),
        .busy(busy_e), .done(done_e));
    cordic_sincos #(.ITER(ITER)) u_sincos (
        .clk(clk), .rst_n(rst_n), .start(start_s), .angle_i(angle),
        .cos_o(cos_o), .sin_o(sin_o), .busy(busy_s), .done(done_s));
    cordic_vector #(.ITER(ITER)) u_vector (
        .clk(clk), .rst_n(rst_n), .start(start_v), .x_i(vx), .y_i(vy),
        .mag_o(mag), .phase_o(phase), .busy(busy_v), .done(done_v));
    cordic_sqrt #(.ITER(ITER)) u_sqrt (
        .clk(clk), .rst_n(rst_n), .start(start_q), .a_i(a), .root_o(root),
        .range_err_o(range_err), .busy(busy_q), .done(done_q));

    integer tests, fails, i, seed;
    real max_err, K, Kh, G, tol_base;

    function real r;                       // Q3.28 to real
        input signed [31:0] v;
        r = $itor(v) / ONE;
    endfunction
    function signed [31:0] q;              // real to Q3.28
        input real v;
        q = $rtoi(v * ONE + (v < 0.0 ? -0.5 : 0.5));
    endfunction
    function real urand;                   // uniform in [lo, hi]
        input real lo, hi;
        urand = lo + (hi - lo) * ($itor({$random(seed)} % 1000001) / 1000000.0);
    endfunction

    task check;
        input [20*8-1:0] name;
        input real got, want, tol;
        real err;
        begin
            tests = tests + 1;
            err = got - want;
            if (err < 0.0) err = -err;
            if (err / tol > max_err) max_err = err / tol;
            if (!(err <= tol)) begin
                fails = fails + 1;
                $display("FAIL %0s: got %.9f want %.9f err %.3e tol %.3e",
                         name, got, want, err, tol);
            end
        end
    endtask

    task run_core;
        input m;
        input [1:0] c;
        input real xr, yr, zr;
        begin
            @(negedge clk);
            mode = m; coord = c; x = q(xr); y = q(yr); z = q(zr); start_c = 1'b1;
            @(negedge clk); start_c = 1'b0;
            while (!done_c) @(negedge clk);
        end
    endtask

    task t_sincos;
        input real t;
        begin
            @(negedge clk); angle = q(t); start_s = 1'b1;
            @(negedge clk); start_s = 1'b0;
            while (!done_s) @(negedge clk);
            check("cos", r(cos_o), $cos(r(angle)), tol_base);
            check("sin", r(sin_o), $sin(r(angle)), tol_base);
            if (verbose) $display("  sincos  %8.2f deg : cos=%10.7f sin=%10.7f",
                                  r(angle)*180.0/PI, r(cos_o), r(sin_o));
        end
    endtask

    task t_vector;
        input real xr, yr;
        real m, e, mgot;
        begin
            @(negedge clk); vx = q(xr); vy = q(yr); start_v = 1'b1;
            @(negedge clk); start_v = 1'b0;
            while (!done_v) @(negedge clk);
            xr = r(vx); yr = r(vy);
            m = $sqrt(xr*xr + yr*yr);
            mgot = ($itor(mag[31:1]) * 2.0 + $itor(mag[0])) / ONE;
            check("magnitude", mgot, m, tol_base * (1.0 + m));
            if (m == 0.0)
                check("phase(0,0)", r(phase), 0.0, 1.0e-9);
            else begin
                e = r(phase) - $atan2(yr, xr);
                if (e >  PI) e = e - 2.0*PI;   // +pi and -pi are one angle
                if (e < -PI) e = e + 2.0*PI;
                check("atan2", e, 0.0, tol_base + 4.0/(ONE*m));
            end
            if (verbose) $display("  vector  (%6.2f,%6.2f) : mag=%10.7f phase=%9.4f deg",
                                  xr, yr, mgot, r(phase)*180.0/PI);
        end
    endtask

    task t_rotate;                         // rotate (xr,yr) by t
        input real xr, yr, t;
        begin
            run_core(1'b0, 2'b00, xr*K, yr*K, t);
            check("rotate x", r(xo), xr*$cos(t) - yr*$sin(t), tol_base * (1.0 + $sqrt(xr*xr + yr*yr)));
            check("rotate y", r(yo), xr*$sin(t) + yr*$cos(t), tol_base * (1.0 + $sqrt(xr*xr + yr*yr)));
            if (verbose) $display("  rotate  (%5.2f,%5.2f) by %8.2f deg : (%10.7f,%10.7f)",
                                  xr, yr, t*180.0/PI, r(xo), r(yo));
        end
    endtask

    task t_linear;
        input real xr, k;
        begin
            run_core(1'b0, 2'b01, xr, 0.0, k);
            check("multiply", r(yo), r(x)*r(z), tol_base * (1.0 + 2.0*$sqrt(r(x)*r(x))));
            if (verbose) $display("  multiply %6.3f * %6.3f = %10.7f", r(x), r(z), r(yo));
            run_core(1'b1, 2'b01, xr, xr*k, 0.0);
            check("divide", r(zo), r(y)/r(x), 2.0*tol_base + 4.0/(ONE*r(x)));
            if (verbose) $display("  divide   %6.3f / %6.3f = %10.7f", r(y), r(x), r(zo));
        end
    endtask

    task t_hyper;
        input real t;
        begin
            run_core(1'b0, 2'b10, Kh, 0.0, t);
            check("cosh", r(xo), $cosh(r(z)), 4.0*tol_base);
            check("sinh", r(yo), $sinh(r(z)), 4.0*tol_base);
            if (verbose) $display("  hyper    z=%6.3f : cosh=%10.7f sinh=%10.7f", r(z), r(xo), r(yo));
            run_core(1'b1, 2'b10, 1.0, 0.6*t, 0.0);
            check("atanh", r(zo), $atanh(r(y)), 4.0*tol_base);
            if (verbose) $display("  atanh    %6.3f = %10.7f", r(y), r(zo));
        end
    endtask

    task t_sqrt;
        input real v;
        begin
            @(negedge clk); a = q(v); start_q = 1'b1;
            @(negedge clk); start_q = 1'b0;
            while (!done_q) @(negedge clk);
            check("sqrt", r(root), $sqrt(r(a)), 8.0*tol_base);
            check("sqrt flag", $itor(range_err), 0.0, 0.5);
            if (verbose) $display("  sqrt     %6.3f = %10.7f", r(a), r(root));
        end
    endtask

    task t_engine;                         // original interface, vectoring
        input real xr, yr;
        real m, e;
        begin
            @(negedge clk);
            mode_e = 1'b1; ex = q(xr*K); ey = q(yr*K); ez = 0; start_e = 1'b1;
            @(negedge clk); start_e = 1'b0;
            while (!done_e) @(negedge clk);
            m = $sqrt(xr*xr + yr*yr);
            check("engine mag", r(exo), m, tol_base * (1.0 + m));
            check("engine y", r(eyo), 0.0, tol_base * (1.0 + m));
            if (m > 0.0) begin
                e = r(ezo) - $atan2(yr, xr);
                if (e >  PI) e = e - 2.0*PI;
                if (e < -PI) e = e + 2.0*PI;
                check("engine atan2", e, 0.0, tol_base + 4.0/(ONE*m));
            end
            if (verbose) $display("  engine  (%6.2f,%6.2f) : mag=%10.7f phase=%9.4f deg",
                                  xr, yr, r(exo), r(ezo)*180.0/PI);
        end
    endtask

    task t_badsqrt;                        // outside 0.04..3.4 must be flagged
        input real v;
        begin
            @(negedge clk); a = q(v); start_q = 1'b1;
            @(negedge clk); start_q = 1'b0;
            while (!done_q) @(negedge clk);
            check("range flag", $itor(range_err), 1.0, 0.5);
            if (verbose) $display("  sqrt     %6.3f : out of range, flag=%b", r(a), range_err);
        end
    endtask

    task t_latency;                        // clocks from start to done
        integer n;
        begin
            @(negedge clk); vx = q(3.0); vy = q(4.0); start_v = 1'b1;
            @(negedge clk); start_v = 1'b0; n = 0;
            while (!done_v) begin @(negedge clk); n = n + 1; end
            check("vec latency", $itor(n), $itor(2*ITER + 1), 0.5);
            @(negedge clk); a = q(1.0); start_q = 1'b1;
            @(negedge clk); start_q = 1'b0; n = 0;
            while (!done_q) begin @(negedge clk); n = n + 1; end
            check("sqrt latency", $itor(n), $itor(ITER), 0.5);
        end
    endtask

    initial begin
        go = 0; finished = 0; verbose = 1; start_e = 0; mode_e = 0; ex = 0; ey = 0; ez = 0;
        clk = 0; rst_n = 0;
        start_c = 0; start_s = 0; start_v = 0; start_q = 0;
        mode = 0; coord = 0; x = 0; y = 0; z = 0; angle = 0; vx = 0; vy = 0; a = 0;
        tests = 0; fails = 0; max_err = 0.0; seed = 12345;

        // CORDIC gains for this ITER
        G = 1.0;
        for (i = 0; i < ITER; i = i + 1) G = G * $sqrt(1.0 + 2.0**(-2*i));
        K = 1.0 / G;
        begin : gain_h
            integer n, s;
            real ah;
            ah = 1.0; s = 1; n = 0;
            while (n < ITER) begin
                ah = ah * $sqrt(1.0 - 2.0**(-2*s)); n = n + 1;
                if ((s == 4 || s == 13) && n < ITER) begin
                    ah = ah * $sqrt(1.0 - 2.0**(-2*s)); n = n + 1;
                end
                s = s + 1;
            end
            Kh = 1.0 / ah;
        end
        // algorithm error (about 2^-(ITER-1)) plus a rounding floor
        tol_base = 1.5 * 2.0**(1-ITER) + 16.0/ONE;

        wait (go);
        $display("===== ITER = %0d =====", ITER);
        repeat (4) @(negedge clk);
        rst_n = 1;

        // boundaries: every quadrant, axes, +/-pi/2 switch points
        for (i = -12; i <= 12; i = i + 1) t_sincos(i * PI / 12.0);
        t_sincos(r(32'sh1921FB54 + 1)); t_sincos(-r(32'sh1921FB54 + 1));
        t_sincos(r(32'sh3243F6A9));     t_sincos(-r(32'sh3243F6A9));
        t_vector( 0.0,  0.0);  t_vector( 1.0,  0.0);  t_vector( 0.0,  1.0);
        t_vector(-1.0,  0.0);  t_vector( 0.0, -1.0);  t_vector( 3.0,  4.0);
        t_vector(-3.0,  4.0);  t_vector(-3.0, -4.0);  t_vector( 3.0, -4.0);
        t_vector( 7.9,  7.9);  t_vector(-8.0, -8.0);  t_vector( 0.01, 0.01);
        t_vector( 3.0,  4.0);  t_vector( 0.0,  0.0);   // zero vector must clear a previous phase
        t_rotate(1.0, 0.0, PI/3);  t_rotate(-2.0, 1.5, -3.0);  t_rotate(3.0, 3.0, 2.0);
        t_linear(1.0, 1.9);  t_linear(3.0, -1.5);  t_linear(0.25, 0.5);
        t_hyper(0.0);  t_hyper(1.11);  t_hyper(-1.11);
        t_sqrt(0.04);  t_sqrt(0.25);  t_sqrt(1.0);  t_sqrt(2.0);  t_sqrt(3.4);

        // critical angles and triangles
        t_sincos(30.0*PI/180.0);  t_sincos(37.0*PI/180.0);  t_sincos(45.0*PI/180.0);
        t_sincos(53.0*PI/180.0);  t_sincos(-53.0*PI/180.0); t_sincos(89.0*PI/180.0);
        t_sincos(91.0*PI/180.0);  t_sincos(127.0*PI/180.0); t_sincos(179.0*PI/180.0);
        t_vector(4.0, 3.0);  t_vector(0.6, 0.8);
        t_engine( 3.0,  4.0);  t_engine(-3.0,  4.0);  t_engine(-3.0, -4.0);
        t_engine( 3.0, -4.0);  t_engine( 1.0,  0.0);  t_engine( 0.0,  1.0);
        t_engine(-1.0,  0.0);  t_engine( 0.0, -1.0);  t_engine( 0.0,  0.0);
        t_rotate(1.0, 0.0, 53.0*PI/180.0);
        t_badsqrt(0.0);  t_badsqrt(0.01);  t_badsqrt(5.0);  t_badsqrt(-1.0);
        t_latency;

        // random sweep
        verbose = 0;
        for (i = 0; i < 200; i = i + 1) begin
            t_sincos(urand(-PI, PI));
            t_vector(urand(-7.9, 7.9), urand(-7.9, 7.9));
            t_rotate(urand(-3.0, 3.0), urand(-3.0, 3.0), urand(-PI, PI));
            t_linear(urand(0.1, 3.0), urand(-1.9, 1.9));
            t_hyper(urand(-1.11, 1.11));
            t_sqrt(urand(0.04, 3.4));
        end

        // saturation: magnitude 11.6 does not fit in Q3.28
        run_core(1'b1, 2'b00, 7.0, 0.0, 0.0);
        check("saturate", $itor(xo), 2147483647.0, 0.5);

        // out-of-range sqrt is flagged
        @(negedge clk); a = q(5.0); start_q = 1'b1;
        @(negedge clk); start_q = 1'b0;
        while (!done_q) @(negedge clk);
        check("range flag", $itor(range_err), 1.0, 0.5);

        // start while busy is ignored, latency is ITER clocks
        @(negedge clk); angle = q(0.5); start_s = 1'b1;
        @(negedge clk); start_s = 1'b0;
        i = 0;
        if (ITER > 2) begin
            angle = q(-1.0); start_s = 1'b1;
            @(negedge clk); start_s = 1'b0; i = 1;
        end
        while (!done_s) begin @(negedge clk); i = i + 1; end
        check("latency", $itor(i), $itor(ITER), 0.5);
        check("busy start", r(sin_o), $sin(0.5), tol_base);

        // reset during an operation
        @(negedge clk); angle = q(1.0); start_s = 1'b1;
        @(negedge clk); start_s = 1'b0; rst_n = 0;
        @(negedge clk); check("reset busy", $itor(busy_s), 0.0, 0.5);
        check("reset out", r(sin_o), 0.0, 1.0e-9);
        rst_n = 1;
        t_sincos(1.0);

        $display("ITER=%0d tests=%0d fails=%0d worst error/tolerance=%.3f",
                 ITER, tests, fails, max_err);
        if (fails == 0) $display("RESULT: PASS");
        else            $display("RESULT: FAIL");
        finished = 1;
    end
endmodule

module tb_cordic_all;
    cordic_tester #(.ITER(8))  t8  ();
    cordic_tester #(.ITER(16)) t16 ();
    cordic_tester #(.ITER(28)) t28 ();

    integer total;

    initial begin
        #1 t8.go = 1;
        wait (t8.finished);   t16.go = 1;
        wait (t16.finished);  t28.go = 1;
        wait (t28.finished);
        total = t8.fails + t16.fails + t28.fails;
        $display("TOTAL tests=%0d fails=%0d", t8.tests + t16.tests + t28.tests, total);
        if (total == 0) $display("FINAL RESULT: PASS");
        else            $display("FINAL RESULT: FAIL");
        $stop;
    end

    initial begin                          // watchdog
        #30000000;
        $display("FINAL RESULT: FAIL (timeout)");
        $stop;
    end
endmodule