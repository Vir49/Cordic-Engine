# CORDIC Engine (Verilog-2001)

Circular (sine, cosine, vectoring), linear (multiply, divide), hyperbolic
(sinh, cosh, atanh) and square root.  Signed Q3.28.

## Modules

    wrappers/  cordic_engine  cordic_sincos  cordic_vector  cordic_sqrt
    core/      cordic_core: input_stage, controller, micro_rotation,
               barrel_shifter, output_stage
    lut/       step_lut, atan_lut, atanh_lut, scale_constants

## Synthesis (Yosys 0.71, `synth -flatten`, generic cells)

| Top | Cells |
|---|---:|
| cordic_core | 2666 |
| cordic_sincos | 1903 |
| cordic_vector | 2372 |
| cordic_sqrt | 1614 (1521 with HEADROOM=0) |

Each top is a separate build; do not add the counts.

`cordic_sqrt` HEADROOM=0 is exact for all supported inputs (0.04 to 3.4), but
root_o is not defined the same way while range_err_o is set.

## Run

    ./run.sh      # self-checking tests, ITER 8 / 16 / 28 (Icarus Verilog)
    ./synth.sh    # netlists in build/ (Yosys)

## Physical design (SKY130, LibreLane)

`cordic_core` only, target clock 50 MHz:

- DRC, LVS and antenna checks: passed
- Hold timing: passed
- Setup timing: not yet met in the slow corner (ss, 100 C, 1.60 V)
- Synthesized standard-cell area: 29,438 um^2

Run: `librelane config.json`

## Not yet done

Meeting setup timing, custom timing constraints, Quartus compile.
