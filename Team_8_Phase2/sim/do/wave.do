add wave sim:/tb_datapath/clk sim:/tb_datapath/rst
add wave -radix hexadecimal sim:/tb_datapath/pc sim:/tb_datapath/sp
for {set i 0} {$i < 8} {incr i} {
    add wave -label R$i -radix hexadecimal sim:/tb_datapath/regs($i)
}
add wave -label CNZ -radix binary sim:/tb_datapath/flags
add wave -radix hexadecimal sim:/tb_datapath/in_port sim:/tb_datapath/out_port
