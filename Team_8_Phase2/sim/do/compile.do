# Run from the repository root.
if {![file isdirectory work]} {vlib work}
vmap work work
vcom -93 rtl/common/cpu_pkg.vhd
vcom -93 rtl/decode/decoder.vhd rtl/hazards/data_hazards.vhd
vcom -93 rtl/execute1/alu.vhd rtl/execute1/datapath.vhd
vcom -93 sim/tb/tb_controls.vhd sim/tb/tb_datapath.vhd
vcom -93 sim/tb/tb_hazards.vhd
