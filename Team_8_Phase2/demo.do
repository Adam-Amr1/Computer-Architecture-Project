# From the project root in ModelSim: do demo.do test1
# Each row contains registers, CCR, OUT, stalls, accepted IRQs, instruction
# count, IRQ pulse edge, end time (ns), and selected RAM address/value pairs.
set demoName $1
set demoCases {
    test1    {{65536 0xFFFFFFFF 0x12345678 0 0 0 0 0} 6 0x12345678 0 0 11 0 210 {}}
    test2    {{5 3 4 32 0xFFFFFFFE 0 1 21} 0 0 0 0 13 0 230 {}}
    datapath {{13 4 4 3 65535 3 13 13} 4 13 5 0 29 0 430 {260 3 261 13}}
    loads    {{0 256 0x12345678 0x12345678 0x2468ACF0 0 0 0} 0 0x2468ACF0 2 0 7 0 180 {260 0x12345678}}
    stack    {{0xABCD 0x1001 0xABCD 0xABCD 1 1 1 1} 4 0xABCD 2 1 20 3 680 {4081 0xABCD}}
    branches {{0 5 0 3 3 0 0 0} 4 3 0 0 26 0 560 {259 0}}
    irq      {{2 256 0x12345678 0x12345678 0x12345678 0x2468ACF0 2 1} 4 0x2468ACF0 2 1 25 19 760 {260 0x12345678 261 0x12345678}}
    halt     {{0 2 0 0 0 0 0 0} 0 1 0 0 5 20 350 {819 1}}
    flags    {{0 5 4 3 0xFFFFFFFE 0 0 0} 6 0xFFFFFFFE 0 0 10 0 280 {}}
    flush    {{0 1 1 1 0 0 0 0} 0 1 0 0 12 0 340 {256 0 4095 0x21}}
}
if {![dict exists $demoCases $demoName]} {error "Choose [dict keys $demoCases]"}
lassign [dict get $demoCases $demoName] demoRegs demoFlags demoOut demoStalls demoIRQs demoCount demoPulse demoTime demoMemory
set root [pwd]
if {![file exists $demoName.mem] || ![file exists sim/do/cpu_compile.do]} {
    error "Open the extracted project directory containing demo.do and the .mem files"
}
if {[info exists demoCompiled] && $demoCompiled eq $root && ![catch {examine /cpu/metrics/instructions}]} {
    restart -f
} else {
    catch {quit -sim}
    do sim/do/cpu_compile.do
    vsim -voptargs=+acc work.cpu
    set demoCompiled $root
}
mem load -infile $demoName.mem -format hex /cpu/core/mem/memory/ram
force -freeze /cpu/clk 0 0ns, 1 5ns -repeat 10ns
force -freeze /cpu/rst 1 0ns, 0 12ns
force -freeze /cpu/in_port 16#12345678
if {$demoPulse > 0} {
    force -freeze /cpu/intr 0 0ns, 1 [expr {10*$demoPulse+2}]ns, 0 [expr {10*$demoPulse+12}]ns
} else {
    force -freeze /cpu/intr 0
}

view wave
catch {delete wave *}
proc demoGroup {title fields} {
    add wave -noupdate -divider $title
    foreach {label radix path} $fields {
        examine /cpu/$path
        add wave -noupdate -label $label -radix $radix /cpu/$path
    }
}
demoGroup "CPU / $demoName" {
    clk binary clk   reset binary rst   INTR binary intr
    PC hex pc   SP hex sp   IN hex in_port   OUT hex out_port   CCR_CNZ binary ccr
    stall binary stall   redirect binary redirect   halted binary halted
}
add wave -noupdate -divider Registers
for {set i 0} {$i < 8} {incr i} {
    add wave -noupdate -label R$i -radix hex /cpu/core/rf/regs($i)
}
demoGroup "1 - Fetch" {
    next_PC hex next_pc   q_a hex q_a   IF_ID.IR hex fetched.ir   IF_ID.NPC hex fetched.npc
    admit binary admit   fetch_block binary fetch_block   load_vector binary load_vector
}
demoGroup "2 - Decode" {
    opcode binary op   Ra unsigned core/ra   Rb unsigned core/rb
    RF_A hex core/a   RF_B hex core/b   reg_write binary core/execute/d.reg_write
}
demoGroup "3 - EX1 and forwarding" {
    x.imm hex x.imm   x.rd unsigned x.rd   x.ra unsigned x.ra   x.rb unsigned x.rb
    alu_op binary x.ctrl.alu_op   immediate hex core/execute/immediate
    raw_A hex x.a   raw_B hex x.b   forwarded_A hex core/execute/a   forwarded_B hex core/execute/b
    ALU_B hex core/execute/alu_b   result hex core/execute/result
    computed binary core/execute/computed   flag_enable binary x.ctrl.flag_en
}
demoGroup "4 - EX2 and RAM" {
    y.result hex y.result   y.rd unsigned y.rd   y.reg_write binary y.ctrl.reg_write
    y.imm hex y.imm   y.D2 hex y.d2   SP_op binary y.ctrl.sp_op
    EA hex core/mem/address_b   addr_B hex core/mem/memory/addr_b
    data_B hex core/mem/memory/data_b   re_B binary core/mem/re_b   we_B binary core/mem/we_b
}
demoGroup "5 - Memory" {
    m.result hex m.result   m.rd unsigned m.rd   mem_to_reg binary m.ctrl.mem_to_reg
    q_b hex q_b   m.D2 hex m.d2   m.reg_write binary m.ctrl.reg_write
}
demoGroup "6 - Write-back" {
    WB_data hex w.wb_data   w.rd unsigned w.rd   w.reg_write binary w.ctrl.reg_write
    w.D2 hex w.d2   w.rd2 unsigned w.rd2   w.reg_write2 binary w.ctrl.reg_write2
    OUT_enable binary w.ctrl.out_en
}
demoGroup "Branches and interrupts" {
    branch binary y.ctrl.branch   taken binary taken   clear_mask binary clear_mask
    return binary returning   pending binary pending   drain binary drain
    drain_count unsigned count   inject binary inject   in_flight binary in_flight
    entry binary entry   vector_addr hex vector_addr   active binary active
    shadow_CCR binary core/execute/shadow   restore binary restore
}
demoGroup "Performance" {
    HLT_fetch_edge unsigned metrics/halt_cycle   instructions unsigned metrics/instructions
    stalls unsigned metrics/stalls   interrupts unsigned metrics/interrupts
}
configure wave -namecolwidth 175
configure wave -valuecolwidth 100
configure wave -timelineunits ns
update
run $demoTime ns
wave zoom full
WaveRestoreCursors [list {Cursor 1} "[expr {($demoTime-2)*1000}] ps" 0]
update
proc demoCheck {path expected {radix hex}} {
    set actual [examine -radix $radix /cpu/$path]
    if {![string equal -nocase $actual $expected]} {
        error "FAIL $path expected $expected, got $actual"
    }
}
demoCheck halted 1
foreach item {active pending in_flight} {demoCheck $item 0}
demoCheck sp 00000FFF
demoCheck ccr $demoFlags
demoCheck out_port [format %08X $demoOut]
demoCheck metrics/stalls $demoStalls decimal
demoCheck metrics/interrupts $demoIRQs decimal
demoCheck metrics/instructions $demoCount decimal
for {set i 0} {$i < 8} {incr i} {
    demoCheck core/rf/regs($i) [format %08X [lindex $demoRegs $i]]
}
foreach {index value} $demoMemory {
    demoCheck core/mem/memory/ram($index) [format %08X $value]
}
if {$demoName eq "halt"} {demoCheck pc 00001015}
set demoCycles [examine -decimal /cpu/metrics/halt_cycle]
echo "PASS $demoName | cycles=$demoCycles instructions=$demoCount stalls=$demoStalls interrupts=$demoIRQs CPI=[format %.3f [expr {double($demoCycles)/$demoCount}]]"
