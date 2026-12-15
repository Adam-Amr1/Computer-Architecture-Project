# Test 5 drives the combinational hazard unit directly. No memory file needed.
do sim/do/compile.do
vsim -voptargs=+acc work.tb_hazards
add wave sim:/tb_hazards/stall
foreach signal {a b d x y m w} {
    add wave -radix hexadecimal sim:/tb_hazards/$signal
}
run -all
wave zoom full
