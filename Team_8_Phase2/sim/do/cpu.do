# Run from repository root, e.g. do sim/do/cpu.do stack.mem 3
# Argument 2 is the rising edge after reset release for a one-cycle IRQ.
if {![info exists root]} {set root [pwd]}
set image $1
set pulse 0
if {[info exists 2]} {set pulse $2}
do [file join $root sim do cpu_compile.do]
vsim -voptargs=+acc work.cpu
mem load -infile $image -format hex /cpu/core/mem/memory/ram
force -freeze /cpu/clk 0 0ns, 1 5ns -repeat 10ns
force -freeze /cpu/rst 1 0ns, 0 12ns
force -freeze /cpu/in_port 16#12345678
if {$pulse > 0} {
    force -freeze /cpu/intr 0 0ns, 1 [expr {10*$pulse+2}]ns, 0 [expr {10*$pulse+12}]ns
} else {
    force -freeze /cpu/intr 0
}
add wave /cpu/clk /cpu/rst /cpu/intr
add wave -hex /cpu/pc /cpu/sp /cpu/in_port /cpu/out_port
add wave -binary /cpu/ccr
for {set i 0} {$i < 8} {incr i} {
    add wave -label R$i -hex /cpu/core/rf/regs($i)
}
add wave /cpu/stall /cpu/redirect /cpu/pending /cpu/active /cpu/halted
run 1 us
wave zoom full
