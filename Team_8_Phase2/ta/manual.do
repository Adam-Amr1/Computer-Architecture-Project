# Team 8 adaptation of the TA template. Start in the directory with ArchFinal.mpf.
set taCase [string toupper $1]
set root [pwd]
source ta/expected.tcl
if {![info exists expected($taCase)]} {error "Use T01 through T07 or C01 through C03"}
catch {quit -sim}
do sim/do/cpu_compile.do
vsim -voptargs=+acc work.cpu
radix -hexadecimal
view wave
catch {delete wave *}
foreach {label path fmt} {
 CLK clk binary RESET rst binary INTR intr binary IN in_port hex OUT out_port hex
 PC pc hex SP sp hex CCR_CNZ ccr binary
} {add wave -noupdate -label $label -radix $fmt /cpu/$path}
for {set i 0} {$i < 8} {incr i} {
 add wave -noupdate -label R$i -radix hex /cpu/core/rf/regs($i)
}
if {[string match C* $taCase]} {
 add wave -noupdate -label FETCH_ADDRESS -radix hex /cpu/core/mem/memory/addr_a
}
configure wave -timelineunits ns
update
force -freeze /cpu/clk 0 0ns, 1 5ns -repeat 10ns
force -freeze /cpu/intr 0
force -freeze /cpu/in_port 16#12345678
mem load -infile ta/$taCase.mem -format hex /cpu/core/mem/memory/ram
force -freeze /cpu/rst 1
run 30 ns
force -freeze /cpu/rst 0
if {$taCase eq "T06"} {force -freeze /cpu/intr 0 0ns, 1 1000ns, 0 1010ns}

if {$taCase eq "T07"} {
 run 300 ns
 force -freeze /cpu/intr 1 0ns, 0 10ns
 run 100 ns
 force -freeze /cpu/rst 1
 run 30 ns
 force -freeze /cpu/rst 0
}
# Rounded up to whole clock periods, with time for older instructions to finish.
array set duration {T01 400 T02 430 T03 520 T04 1020 T05 550 T06 6010 T07 250 C01 8770 C02 4130 C03 14040}
run $duration($taCase) ns
wave zoom full
echo "Manual run $taCase. Compare waves to the corresponding ASM header."
