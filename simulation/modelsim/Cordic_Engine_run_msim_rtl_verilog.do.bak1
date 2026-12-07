transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vlog -vlog01compat -work work +incdir+F:/new_proj/Cordic_Engine {F:/new_proj/Cordic_Engine/cordic_engine.v}
vlog -vlog01compat -work work +incdir+F:/new_proj/Cordic_Engine {F:/new_proj/Cordic_Engine/cordic_atan_lut.v}

vlog -vlog01compat -work work +incdir+F:/new_proj/Cordic_Engine {F:/new_proj/Cordic_Engine/tb_cordic_sincos.v}

vsim -t 1ps -L altera_ver -L lpm_ver -L sgate_ver -L altera_mf_ver -L altera_lnsim_ver -L cyclonev_ver -L cyclonev_hssi_ver -L cyclonev_pcie_hip_ver -L rtl_work -L work -voptargs="+acc"  tb_cordic_sincos

add wave *
view structure
view signals
run -all
