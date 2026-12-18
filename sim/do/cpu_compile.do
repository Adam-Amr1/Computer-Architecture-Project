# Set root before sourcing from a separate batch build directory.
if {![info exists root]} {set root [pwd]}
if {![file isdirectory work]} {vlib work}
if {![file exists ArchFinal.mpf]} {
    if {![file exists modelsim.ini]} {vmap -c}
    vmap work work
}
# Share the synthesis source list and compile order with Quartus.
set qsf [open [file join $root quartus cpu.qsf] r]
while {[gets $qsf line] >= 0} {
    if {[regexp {^set_global_assignment -name VHDL_FILE (.+)$} $line -> source_file]} {
        vcom -93 [file join $root quartus $source_file]
    }
}
close $qsf
