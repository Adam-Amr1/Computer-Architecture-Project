# Batch run from repository root, after assembling the four images.
onerror {quit -code 1}
onbreak {quit -code 1}
if {![file exists modelsim.ini]} {vmap -c}
do sim/do/compile.do
vcom -93 rtl/decode/register_file.vhd rtl/memory/unified_ram.vhd rtl/execute2/memory_stage.vhd rtl/writeback/writeback.vhd rtl/top/cpu.vhd
vcom -93 sim/tb/tb_member3.vhd sim/tb/tb_memory_edges.vhd
set BreakOnAssertion 2

proc check_program {name scenario expected} {
    vsim -voptargs=+acc -gscenario=$scenario work.tb_member3
    mem load -infile $name.mem -format hex /tb_member3/dut/mem/memory/ram
    run -all
    if {[examine /tb_member3/passed] != 1} {error "Incomplete test $name"}
    set i 0
    foreach value $expected {
        set actual [examine -radix hex /tb_member3/dut/rf/regs($i)]
        if {![string equal -nocase $actual $value]} {error "$name R$i was $actual, expected $value"}
        incr i
    }
    echo "PASS member3 $name"
    quit -sim
}
check_program test1 1 {00010000 FFFFFFFF 12345678 00000000 00000000 00000000 00000000 00000000}
check_program test2 2 {00000005 00000003 00000004 00000020 FFFFFFFE 00000000 00000001 00000015}
check_program datapath 3 {0000000D 00000004 00000004 00000003 0000FFFF 00000003 0000000D 0000000D}
check_program stack 4 {0000ABCD 00001001 0000ABCD 0000ABCD 00000001 00000001 00000001 00000001}
vsim work.tb_memory_edges
run -all
if {[examine /tb_memory_edges/passed] != 1} {error "Incomplete edge checks"}
echo "PASS member3 memory edges"
quit -code 0
