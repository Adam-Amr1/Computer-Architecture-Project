# Team 8 adaptation of the TA template. Start in the directory with ArchFinal.mpf.
set taCase [string toupper $1]
set root [pwd]
source ta/expected.tcl
if {![info exists expected($taCase)]} {error "Use T01 through T07 or C01 through C03"}
catch {quit -sim}
do sim/do/cpu_compile.do
vsim -voptargs=+acc -gDYNAMIC_PREDICTION=true work.cpu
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
proc taRead {path {fmt hex}} {
 return [string toupper [examine -radix $fmt /cpu/$path]]
}
proc taCheck {path want {fmt hex}} {
 set got [taRead $path $fmt]
 if {$got ne $want} {error "FAIL $::taCase $path expected $want got $got"}
}
proc taProgram {name} {
 global expected
 foreach {regs flags outputs memory count} $expected($name) break
 set seen {}
 set hit -1
 set stop 5000
 for {set k 0} {$k < $stop} {incr k} {
   # At each falling edge the RAM address is ready for the next rising edge.
   if {$count && $hit < 0 && [taRead core/mem/memory/addr_a] eq "300"} {set hit $k}
   set writing [taRead w.ctrl.out_en binary]
   run 10 ns
   if {$writing eq "1"} {lappend seen [taRead out_port]}
   if {$stop == 5000 && [taRead halted binary] eq "1"} {set stop [expr {$k+11}]}
 }
 taCheck halted 1 binary
 for {set i 0} {$i < 8} {incr i} {taCheck core/rf/regs($i) [lindex $regs $i]}
 taCheck sp 00000FFF
 taCheck ccr $flags binary
 taCheck out_port [lindex $outputs end]
 foreach {addr word} $memory {taCheck core/mem/memory/ram($addr) $word}
 if {$seen ne $outputs} {error "FAIL $name OUT expected $outputs got $seen"}
 if {$name eq "T06"} {taCheck metrics/interrupts 1 decimal}
 if {$count} {
   if {$hit < 0} {error "HLT address 300 not seen"}
   taCheck metrics/halt_cycle [expr {$hit+1}] decimal
   taCheck metrics/instructions [expr {$count+1}] decimal
   echo "$name HLT sample [expr {35+10*$hit}] ns | cycles=$hit instructions=$count CPI=[format %.4f [expr {double($hit)/$count}]]"
 }
 echo "$name OUT=$seen CCR(CNZ)=$flags"
}
taProgram $taCase
if {$taCase eq "T07"} {
 run 10 ns
 set oldPC [taRead pc]
 force -freeze /cpu/intr 1 0ns, 0 10ns
 run 100 ns
 taCheck halted 1 binary
 taCheck pc $oldPC
 taCheck metrics/interrupts 0 decimal
 taCheck core/rf/regs(7) 00000000
 taCheck out_port 000000EE
 force -freeze /cpu/rst 1
 run 30 ns
 taCheck halted 0 binary
 force -freeze /cpu/rst 0
 taProgram $taCase
}
wave zoom full
echo "PASS official $taCase"
