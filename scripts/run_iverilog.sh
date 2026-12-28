#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
RTL="rtl/lut/cordic_atan_lut.v rtl/lut/cordic_atanh_lut.v rtl/lut/cordic_step_lut.v rtl/lut/cordic_scale_constants.v rtl/core/cordic_input_stage.v rtl/core/cordic_controller.v rtl/core/cordic_barrel_shifter.v rtl/core/cordic_micro_rotation.v rtl/core/cordic_output_stage.v rtl/core/cordic_core.v rtl/wrappers/cordic_engine.v rtl/wrappers/cordic_sincos.v rtl/wrappers/cordic_vector.v rtl/wrappers/cordic_sqrt.v"
for n in 8 16 28; do
    iverilog -g2005 -Wall -s tb_cordic -Ptb_cordic.ITER=$n -o "build/tb_$n.vvp" $RTL tb/tb_cordic.v
    vvp "build/tb_$n.vvp" | tee "build/tb_$n.log"
    grep -q "RESULT: PASS" "build/tb_$n.log"
done
iverilog -g2012 -Wall -s tb_cordic_all -o build/tb_all.vvp $RTL tb/cordic_tester.v
vvp -n build/tb_all.vvp | tee build/tb_all.log
grep -q "FINAL RESULT: PASS" build/tb_all.log
