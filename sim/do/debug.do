add wave sim:/tb_datapath/stall
foreach signal {fetched x y m w} {
    add wave -radix hexadecimal sim:/tb_datapath/$signal
}
foreach signal {a b alu_b result computed shadow} {
    add wave -radix hexadecimal sim:/tb_datapath/dut/$signal
}
