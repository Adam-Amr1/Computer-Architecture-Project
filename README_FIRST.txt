# Team 8 | Run the processor and find your files

## First run in ModelSim

1. Extract the whole ZIP into a writable folder. Keep the subfolders together.
2. Start ModelSim. Choose **File > Open > Project** and open **ArchFinal.mpf** inside the extracted folder. The project sets the working directory.
3. Click the **Transcript** prompt. Paste the following line and press Enter.

~~~tcl
do demo.do test1
~~~

Wait for **PASS test1**. The first run builds the VHDL library, loads the program and opens the waveform. The ten included programs already have memory images. They require only ModelSim. The reference simulator is ModelSim Intel FPGA Starter Edition 10.5b on Windows.

## Run one command at a time

Wait for the prompt before switching tests. Each command replaces the previous simulation and waveform. The script supplies clock, reset, input and any required interrupt.

| Transcript command | What to show | Expected result |
|---|---|---|
| `do demo.do test1` | Compare raw_A and forwarded_A at 47 ns | OUT = 12345678, zero stalls |
| `do demo.do test2` | Arithmetic, borrow and shifts | R3 = 00000020, R4 = FFFFFFFE |
| `do demo.do datapath` | Both SWAP writes, load-use gaps | Five stalls, OUT = 0000000D |
| `do demo.do loads` | Store and load at hex address 104 | Two stalls, OUT = 2468ACF0 |
| `do demo.do stack` | SP, CALL, RET, vector addresses and RTI | SP returns to 00000FFF, OUT = 0000ABCD |
| `do demo.do branches` | Taken branches, flag clears and loop | R3 = 3 |
| `do demo.do irq` | Pulse during a stall at edge 19 | One external entry, R7 = 1 |
| `do demo.do halt` | Interrupt after halt | PC holds 00001015, OUT = 1 |
| `do demo.do flags` | Signed IADD, carry and borrow | CCR = 110 |
| `do demo.do flush` | Wrong-path flag, store and HLT suppression | R7 = 0, RAM[100 hex] = 0 |

The Transcript reports checks on the eight registers, flags, SP, OUT, halt and interrupt state, accepted IRQs, stalls, executed instruction count and selected RAM values. CPI uses the actual HLT fetch edge. A successful run prints a line like this.

~~~text
PASS test1 | cycles=12 instructions=11 stalls=0 interrupts=0 CPI=1.091
~~~

## Team file guide

Use the **Project** tab to open a VHDL file by name. Line numbers below refer to this ZIP. Adam owns Member 1. Members 2 and 3 are open for the team to assign. Start with the first file for your role.

### Member 1 | Adam Amr | Fetch, branches and processor control

- **rtl/top/cpu.vhd**, entity **cpu** starting at line 55. Lines 63–87 connect the controller to the core. Lines 88–112 resolve EX2 branches, select the flag to clear, detect blocked fetch and decide when an external interrupt can enter.
- **rtl/top/cpu.vhd**, lines 113–143. Trace next_pc, incoming and admit. This implements Fetch and IF/ID. The rtl/fetch folder is reserved.
- **rtl/top/cpu.vhd**, lines 145–187. Follow reset, the PC and IF/ID registers, halt, pending, the five-edge drain and RTI. Lines 189–240 count cycles and instructions for simulation only.
- **Tests:** tests/programs/directed/branches.asm, flush.asm, irq.asm and halt.asm. Use docs/performance.md for CPI. Explain why an older redirect wins over a stall and how the correct return PC survives a pending interrupt.

### Member 2 | Decode, EX1 and data hazards

- **rtl/decode/decoder.vhd** converts opcodes into read enables, ALU selection, branch controls, stack operations and write enables.
- **rtl/execute1/datapath.vhd** connects Decode, forwarding, immediate extension and the ALU. Lines 55–98 register ID/EX1 and EX1/EX2. Lines 100–127 update the CCR and shadow flags.
- **rtl/execute1/alu.vhd** calculates arithmetic and logic results, carry or borrow, sign and zero.
- **rtl/hazards/data_hazards.vhd** selects forwarded A and B independently, checks both SWAP destinations and requests load-use stalls.
- **Tests:** sim/tb/tb_controls.vhd, tb_datapath.vhd and tb_hazards.vhd. Use tests/programs/directed/datapath.asm and flags.asm. Explain why INC can see a preceding LDM immediately but must wait for LDD.

### Member 3 | Memory, stack, write-back and wiring

- **rtl/decode/register_file.vhd** implements R0–R7, asynchronous reads and falling-edge writes. Show the two destinations of SWAP.
- **rtl/memory/unified_ram.vhd** defines one 4096-word RAM. Port A reads instructions or vectors. Port B reads and writes data or the stack on rising edges.
- **rtl/execute2/memory_stage.vhd** selects effective and stack addresses, updates SP, computes vector locations, gates memory access on reset or flush and registers EX2/MEM.
- **rtl/writeback/writeback.vhd** selects the ALU result or q_b for MEM/WB and updates OUT at the end of WB.
- **rtl/top/cpu.vhd**, entity **cpu_core**, lines 7–48. Follow the register file, execution, memory and write-back instances. Review the shared connection to cpu at lines 78–86.
- **Tests:** sim/tb/tb_member3.vhd and tb_memory_edges.vhd, plus tests/programs/directed/stack.asm and loads.asm. Explain why PUSH uses SP, POP uses SP+1 and an older return must suppress a younger RAM write.
- **FPGA:** quartus/cpu.qpf, cpu.qsf and program.mif. Quartus compilation and M10K evidence remain separate from the ModelSim checks.

### Shared files and handoffs

| File | What everyone should know |
|---|---|
| rtl/common/cpu_pkg.vhd | Opcodes, control fields, record types and NOP constants |
| rtl/top/cpu.vhd | Member 1 drives control in cpu. Member 3 connects the datapath in cpu_core. Member 2 requests stalls and receives flush controls through datapath.vhd. |
| demo.do | Program selection, expected values, waveform groups and result checks |
| sim/do/cpu_compile.do | Reads the RTL file order from quartus/cpu.qsf |
| sim/integration.py and sim/do/integration.do | Automated tests including multiple interrupt timings and generated programs |
| assembler/assembler.py | Turns assembly into simulation .mem or Quartus .mif images |
| tests/programs/test1.asm and test2.asm | Official inputs. See tests/expected/results.md for final states |
| docs/INTERFACES.md and docs/integration.md | Pipeline handoffs, interrupt timing and verification details |

Trace one instruction with the whole team. For LDM R0,FFFF in test1, inspect q_a at 17 ns, fetched.ir at 27 ns, result at 37 ns, y.result at 47 ns, m.result at 57 ns, WB_data at 67 ns and R0 at 72 ns. The short waveform names x, y, m and w correspond to ID/EX1, EX1/EX2, EX2/MEM and MEM/WB.

## Troubleshooting and development

- If ModelSim cannot find demo.do, reopen ArchFinal.mpf from the extracted folder. Check `file exists demo.do` in the Transcript. It should print 1.
- An Extended Dataflow license warning can appear in Starter Edition. The Wave window and simulation checks work independently of that tool.
- After editing VHDL, run `quit -sim` once, then rerun the demo to recompile. After editing assembly, regenerate its .mem file. The demo expectations apply to the supplied programs.
- For a custom program or the full Python regression, see docs/integration.md. The simulation clock is a test setting. Actual FPGA timing and resource usage require Quartus.
