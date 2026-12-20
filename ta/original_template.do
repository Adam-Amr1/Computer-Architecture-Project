# Replace every <...> with the names from the team's design. Clock period used here: 10 ns.
# One .do run = one test program. Assemble the test with the team's assembler first.

vsim work.<top_entity>
radix -hexadecimal

# Main signals only (keep the wave clean)
add wave -position end sim:/<top>/clk sim:/<top>/reset sim:/<top>/intr
add wave -position end sim:/<top>/in_port sim:/<top>/out_port
add wave -position end sim:/<top>/pc sim:/<top>/sp sim:/<top>/flags
add wave -position end sim:/<top>/r0 sim:/<top>/r1 sim:/<top>/r2 sim:/<top>/r3
add wave -position end sim:/<top>/r4 sim:/<top>/r5 sim:/<top>/r6 sim:/<top>/r7

# Clock and inputs
force -freeze sim:/<top>/clk 0 0, 1 {5 ns} -r 10 ns
force sim:/<top>/intr 0 0
force sim:/<top>/in_port 16#12345678 0        ;# only T02 uses IN; hold it constant for the whole run

# Load the memory image (adapt to the team's memory file format and RAM instance name)
mem load -infile <test>.mem -format hex /<top>/<ram_instance>/<memory_array>

# Reset, then release
force sim:/<top>/reset 1 0
run 30 ns
force sim:/<top>/reset 0 0
# Record the time the reset is released: cycle 0 = the first rising clock edge after this point.

# --- T06 only: one-cycle INTR.IN pulse about 100 cycles (1000 ns) after reset is released ---
# force sim:/<top>/intr 1 {1000 ns}, 0 {1010 ns}

# --- T07 only: after the processor has halted, pulse INTR.IN once, then reset and rerun ---
# run <enough ns to reach HLT>
# force sim:/<top>/intr 1 0, 0 {10 ns}
# run 100 ns
# force sim:/<top>/reset 1 0
# run 30 ns
# force sim:/<top>/reset 0 0

run <ns until the final HLT address is fetched, plus 100 ns>

# CPI tests (C01-C03): note the time when the instruction memory address first equals the final HLT address.
#   cycles = (that time - time of the first clock edge after reset release) / 10 ns