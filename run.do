# ModelSim: from the project root run: vsim -c -do run.do
vlib work
vlog rtl/lut/cordic_atan_lut.v rtl/lut/cordic_atanh_lut.v rtl/lut/cordic_step_lut.v rtl/lut/cordic_scale_constants.v rtl/core/cordic_input_stage.v rtl/core/cordic_controller.v rtl/core/cordic_barrel_shifter.v rtl/core/cordic_micro_rotation.v rtl/core/cordic_output_stage.v rtl/core/cordic_core.v rtl/wrappers/cordic_engine.v rtl/wrappers/cordic_sincos.v rtl/wrappers/cordic_vector.v rtl/wrappers/cordic_sqrt.v tb/tb_cordic.v
onfinish stop
foreach n {8 16 28} {
    vsim -gITER=$n work.tb_cordic
    run -all
    quit -sim
}
quit -f
