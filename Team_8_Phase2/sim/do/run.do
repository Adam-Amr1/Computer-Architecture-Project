# do sim/do/run.do test1.mem 1
# Use scenario 0 to inspect a custom straight-line image without expected values.
# Capture internal signals before the first clock, even for a custom image.
set show_datapath_debug [expr {$2 == 3 || $2 == 0}]
do sim/do/compile.do
vsim -voptargs=+acc -gimage_file=$1 -gscenario=$2 work.tb_datapath
do sim/do/wave.do
if {$show_datapath_debug} {do sim/do/debug.do}
run -all
wave zoom full
