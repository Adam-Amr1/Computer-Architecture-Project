# do sim/do/run.do test1.mem 1
# Use scenario 0 to inspect a custom straight-line image without expected values.
do sim/do/compile.do
vsim -voptargs=+acc -gimage_file=$1 -gscenario=$2 work.tb_datapath
do sim/do/wave.do
run -all
