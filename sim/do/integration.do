# Batch only. sim/integration.py generates the images in the build directory.
onerror {quit -code 1}
onbreak {quit -code 1}
set root [file normalize ../..]
do ../do/cpu_compile.do
set BreakOnAssertion 2
foreach bench {controls hazards datapath member3 memory_edges} {
    vcom -93 ../tb/tb_$bench.vhd
}
foreach bench {controls hazards memory_edges} {
    vsim work.tb_$bench
    run -all
    if {$bench eq "memory_edges"} {
        if {[examine /tb_memory_edges/passed] != 1} {error "Incomplete memory edge checks"}
        echo "PASS memory edges"
    }
    quit -sim
}
foreach name {test1 test2 datapath} scenario {1 2 3} {
    vsim -gimage_file=$name.mem -gscenario=$scenario work.tb_datapath
    run -all
    quit -sim
}

proc check {path expected} {
    set value [examine -hex $path]
    if {![string equal -nocase $value $expected]} {
        error "$path expected $expected, got $value"
    }
}
proc registers {values} {
    set i 0
    foreach v $values {
        check /cpu/core/rf/regs($i) [format %08X $v]
        incr i
    }
}
foreach name {test1 test2 datapath stack} scenario {1 2 3 4} {
    vsim -voptargs=+acc -gscenario=$scenario work.tb_member3
    mem load -infile $name.mem -format hex /tb_member3/dut/mem/memory/ram
    run -all
    check /tb_member3/passed 1
    echo "PASS isolated $name"
    quit -sim
}
proc memory {index value} {
    check /cpu/core/mem/memory/ram($index) [format %08X $value]
}
proc start_case {name pulse} {
    restart -f
    mem load -infile $name.mem -format hex /cpu/core/mem/memory/ram
    force -freeze /cpu/clk 0 0ns, 1 5ns -repeat 10ns
    force -freeze /cpu/rst 1 0ns, 0 12ns
    force -freeze /cpu/in_port 16#12345678
    if {$pulse > 0} {
        force -freeze /cpu/intr 0 0ns, 1 [expr {10*$pulse+2}]ns, 0 [expr {10*$pulse+12}]ns
    } else {
        force -freeze /cpu/intr 0
    }
}
proc verify {name regs flags out stalls irqs count} {
    check /cpu/halted 1
    check /cpu/active 0
    check /cpu/pending 0
    check /cpu/in_flight 0
    check /cpu/sp 00000FFF
    check /cpu/ccr $flags
    check /cpu/out_port [format %08X $out]
    registers $regs
    set cycles [examine -decimal /cpu/metrics/halt_cycle]
    # Compare request edges independently of the instruction count.
    set expectedEdges {test1 11 test2 13 datapath 34 branches 47 flush 25}
    if {[dict exists $expectedEdges $name] && $cycles != [dict get $expectedEdges $name]} {
        error "$name unexpected HLT request edge $cycles"
    }
    set retired [examine -decimal /cpu/metrics/instructions]
    set delays [examine -decimal /cpu/metrics/stalls]
    set accepted [examine -decimal /cpu/metrics/interrupts]
    if {$accepted != $irqs || ($stalls >= 0 && $delays != $stalls) || $retired != $count} {
        error "$name unexpected IRQs=$accepted stalls=$delays instructions=$retired"
    }
    echo "PASS CPU $name cycles=$cycles instructions=$retired stalls=$delays interrupts=$accepted"
}
vsim -voptargs=+acc work.cpu
start_case test1 0
run 500 ns
verify test1 {65536 0xFFFFFFFF 0x12345678 0 0 0 0 0} 6 0x12345678 0 0 11
start_case test2 0
run 500 ns
verify test2 {5 3 4 32 0xFFFFFFFE 0 1 21} 0 0 0 0 13
start_case datapath 0
run 600 ns
verify datapath {13 4 4 3 65535 3 13 13} 4 13 5 0 29
memory 260 3
memory 261 13

start_case stack 3
run 1 us
verify stack {0xABCD 0x1001 0xABCD 0xABCD 1 1 1 1} 4 0xABCD 2 1 20
memory 4081 0xABCD
start_case branches 0
run 1 us
verify branches {0 5 0 3 3 0 0 0} 4 3 0 0 26
memory 259 0
start_case flush 0
run 700 ns
verify flush {0 1 1 1 0 0 0 0} 0 1 0 0 12
memory 256 0
memory 4095 0x21
start_case loads 0
run 300 ns
verify loads {0 256 0x12345678 0x12345678 0x2468ACF0 0 0 0} 0 0x2468ACF0 2 0 7
memory 260 0x12345678
start_case flags 0
run 400 ns
verify flags {0 5 4 3 0xFFFFFFFE 0 0 0} 6 0xFFFFFFFE 0 0 10

# Check the interrupted PC on the actual stack before a later CALL/INT reuses it.
# The pulse edge is numbered from the first rising edge after reset release.
foreach {pulse saved} {0 -1 2 64 6 65 11 17 14 20 19 24 22 26 25 32 26 32 30 35 32 35 36 -1 53 -1 65 -1} {
    start_case irq $pulse
    set expected [expr {$saved >= 0}]
    if {$pulse == 0} {
        run 60 ns
        memory 4095 17
        check /cpu/sp 00000FFE
    }
    if {$expected} {
        set found 0
        for {set i 0} {$i < 85} {incr i} {
            run 10 ns
            if {[examine -decimal /cpu/metrics/interrupts] == 1} {
                set found 1
                set sp [examine -unsigned /cpu/sp]
                memory [expr {$sp+1}] $saved
                break
            }
        }
        if {!$found} {error "Lost interrupt at edge $pulse"}
    }
    run 1 us
    verify irq-$pulse [list 2 256 0x12345678 0x12345678 0x12345678 0x2468ACF0 2 $expected] 4 0x2468ACF0 2 $expected [expr {23+2*$expected}]
    memory 260 0x12345678
    memory 261 0x12345678
}

start_case halt 20
run 150 ns
check /cpu/pc 00001015
registers {0 2 0 0 0 0 0 0}
run 200 ns
verify halt {0 2 0 0 0 0 0 0} 0 1 0 0 5
check /cpu/pc 00001015
memory 819 1
force -freeze /cpu/rst 1
run 12 ns
memory 819 1
registers {0 0 0 0 0 0 0 0}
check /cpu/out_port 00000000
force -freeze /cpu/rst 0
run 200 ns
verify restart {0 2 0 0 0 0 0 0} 0 1 0 0 5
source generated.tcl
echo "PASS integrated regression"
quit -code 0
