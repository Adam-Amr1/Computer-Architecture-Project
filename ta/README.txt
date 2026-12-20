Team 8 | Official test rehearsal
Open ArchFinal.mpf in ModelSim. Run one command at a time from the project root.
do ta/run_test.do T01
do ta/run_test.do T02
do ta/run_test.do T03
do ta/run_test.do T04
do ta/run_test.do T05
do ta/run_test.do T06
do ta/run_test.do T07
do ta/run_test.do C01
do ta/run_test.do C02
do ta/run_test.do C03

Each command replaces the active simulation. Save waves first if needed.
This is the TA template adapted for Team 8, with added checks. manual.do is the
simpler version for a visual demonstration, e.g. do ta/manual.do C01.
original_template.do contains the unmodified placeholders for reference only.
T06 has a 1030 to 1040 ns interrupt. T07 pulses INTR while halted and resets.
Place the waveform cursor near the end for final values. Check the whole OUT
sequence in the ASM header. An OUT writing zero to zero has no visible transition.
Our CCR is CNZ and the TA headers are ZNC. All addresses and data in ASM are hex.
Check T03 and C02 in the Memory window at /cpu/core/mem/memory/ram.
CPI uses first rising edge 35 ns as cycle 0. Read FETCH_ADDRESS = 300 at the
sampling rising edge. Cycles = (sample ns - 35)/10. Counts exclude final HLT.
The scripts still need testing in ModelSim. Check the first error if one appears.
Images assembled from the supplied programs with the project assembler.
Example to rebuild from project root on Windows:
py assembler/assembler.py ta/T01_alu_flags.asm -o ta/T01.mem
