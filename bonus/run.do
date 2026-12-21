# do bonus/run.do B1 static   or   do bonus/run.do B1 dynamic
set name [string toupper $1]
set mode [string tolower $2]
if {$name ni {B1 B2} || $mode ni {static dynamic}} {error "Use B1|B2 static|dynamic"}
catch {quit -sim}
set root [pwd]
do sim/do/cpu_compile.do
set enabled [expr {$mode eq "dynamic" ? "true" : "false"}]
vsim -voptargs=+acc -gDYNAMIC_PREDICTION=$enabled work.cpu
if {![batch_mode]} {
 view wave
 add wave -radix hex /cpu/pc /cpu/next_pc /cpu/ccr /cpu/predicted /cpu/pred_y /cpu/taken /cpu/branch_miss /cpu/redirect
 add wave -radix unsigned /cpu/metrics/instructions /cpu/metrics/stalls /cpu/metrics/halt_cycle
}
force -freeze /cpu/clk 0 0ns, 1 5ns -repeat 10ns
force -freeze /cpu/intr 0
force -freeze /cpu/in_port 0
mem load -infile bonus/$name.mem -format hex /cpu/core/mem/memory/ram
force -freeze /cpu/rst 1
run 30 ns
force -freeze /cpu/rst 0
set seen {}
for {set k 0} {$k < 2500} {incr k} {
 set writing [examine -radix binary /cpu/w.ctrl.out_en]
 run 10 ns
 if {$writing eq "1"} {lappend seen [string toupper [examine -radix hex /cpu/out_port]]}
}
if {$name eq "B1"} {set expectedOut "000006EA 0000003C"} else {set expectedOut "00000168 00000000"}
if {$seen ne $expectedOut} {error "FAIL OUT sequence $seen expected $expectedOut"}
proc bonusRead {s {r hex}} {return [string toupper [examine -radix $r /cpu/$s]]}
if {[bonusRead halted] ne "1"} {error "Did not halt"}
set expected [expr {$name eq "B1" ? "0000003C 0000003C 00000000 000006EA 00000000 00000000 00000000 00000000" : "00000168 0000000A 0000000A 00000000 00000000 00000000 00000000 00000000"}]
set actual {}
for {set i 0} {$i < 8} {incr i} {lappend actual [bonusRead core/rf/regs($i)]}
if {$name eq "B1"} {set flags "001"} else {set flags "101"}
if {$actual ne $expected || [bonusRead ccr binary] ne $flags || [bonusRead sp] ne "00000FFF"} {
 error "FAIL $name $mode registers=$actual flags=[bonusRead ccr binary] sp=[bonusRead sp]"
}
set cycles [expr {[bonusRead metrics/halt_cycle decimal]-1}]
set ins [expr {[bonusRead metrics/instructions decimal]-1}]
set want [expr {$name eq "B1" ? 248 : 369}]
if {$ins != $want} {error "FAIL instruction count $ins expected $want"}
echo "PASS $name $mode | cycles=$cycles instructions=$ins CPI=[format %.4f [expr {double($cycles)/$ins}]] regs=$actual"
if {![batch_mode]} {wave zoom full}

