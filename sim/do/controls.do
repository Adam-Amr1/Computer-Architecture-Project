# Run with no simulation loaded. Show only the signals used in the checks.
do sim/do/compile.do
vsim -voptargs=+acc work.tb_controls
foreach signal {clk rst flush_id flush_ex kill save restore clear flags stall} {
    add wave -radix binary sim:/tb_controls/$signal
}
add wave -radix binary sim:/tb_controls/dut/shadow
foreach signal {f x y} {
    add wave -radix hexadecimal sim:/tb_controls/$signal
}
run -all
wave zoom full
