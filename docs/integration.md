# Six-stage CPU integration and verification

The synthesizable entry point is `cpu` in `rtl/top/cpu.vhd`. Its ports are
clk, rst, intr, in_port and out_port. The core still exposes the stage records
to the isolated testbench. In normal execution the controller drives every
fetch and flush input. The CPU instantiates one RAM and one register file.

## Running the tests

From the repository root with Python 3.8+ and ModelSim, run

```powershell
python sim/integration.py
```

The runner uses VSIM if defined, then vsim on PATH, then the local
ArchModelSim installation link. Set VSIM to the executable path if needed.
The script assembles programs, compiles the Quartus VHDL source list in
VHDL-93 mode and runs in `sim/work` to avoid changing a GUI project library.
See `sim/work/regression.log` for individual PASS lines and failures.
Generated mixed programs, images and expected values remain there for replay.

## Viewing the integrated waveform

Start ModelSim in the repository root with no simulation loaded. After the
Python run, use the Transcript commands below, one scenario at a time.

```tcl
do sim/do/cpu.do sim/work/test1.mem
quit -sim
do sim/do/cpu.do sim/work/irq.mem 19
```

The optional second argument selects the rising edge for a single-cycle
external pulse, starting at 1 after reset release. The clock period is 10 ns.
The input port is 12345678 hex. For irq at edge 19, watch stall, pending,
SP and active. The handler increments R7 once. RTI resumes at 18 hex.
The final output is 2468ACF0, R7 is 1 and SP is 00000FFF.
The display runs for one microsecond. For longer programs use `run 1 us`
again until halted and allow older writes to finish. To load a different
program, generate its image with the assembler and pass that path to cpu.do.

Inspect cycle and instruction counts after halt with

```tcl
examine -decimal /cpu/metrics/halt_cycle
examine -decimal /cpu/metrics/instructions
examine -decimal /cpu/metrics/stalls
```

See [performance](performance.md) for the counting convention. The metrics
block is excluded from synthesis. It distinguishes admitted NOPs from
pipeline bubbles and excludes internal INTR operations.

## Control flow and timing

Reset selects address zero for the synchronous instruction port. The first
edge after release loads the PC from q_a. During normal execution q_a holds
the instruction at PC. The next rising edge captures it with PC+1 into IF/ID
and requests the next address. Control transfers replace the next address
and insert bubbles. Reset should span both a rising and a falling clock edge.

EX2 branches use live C,N,Z. The tested flag clears only when taken. A
software or external interrupt pushes D2 through Port B while Port A reads
the vector. The following edge selects the vector contents. MEM returns use
q_b. RTI restores the shadow flags. A HLT blocks new work starting in ID and
becomes permanent only in EX2 after older redirects have been checked.
Reset releases halt. See [hazards](hazards.md) for priority and pending IRQs.

## Evidence from ModelSim 10.5b, 2026-12-17

The archived log uses the earlier IF/ID cycle convention. See [current CPI results](performance.md).

The integrated tests drive the actual cpu pins, load RAM and inspect final
registers, SP, flags, OUT, halt, interrupt state and instruction counts.
Selected memory and return addresses are also checked.

| Test group | Runs | Checks |
|---|---:|---|
| test1, test2, datapath, stack | 4 | Official outputs, SWAP, dependencies, stack and vectors |
| branches, flush, loads, flags | 4 | Loops, flag clears, killed writes, CALL, borrow and load-use |
| irq | 14 | Baseline plus 13 pulse timings including CALL, RET, stalls, branches, software entry, handler and halt |
| halt and restart | 2 | Older writes, high PC bits, ignored pulse, RAM retention and restart |
| SHL and SHR | 8 | Counts 0, 1, 31 and 32 with carry |
| Mixed streams | 12 | 130 instructions per seed against a Python model, including 16 data words |

All 44 integrated runs passed. Ten additional isolated runs cover controls,
hazards, memory edges, three datapath scenarios and four Member 3 scenarios.
Assembler encoding and invalid-input checks passed. This is directed and
seeded coverage, not exhaustive verification of all instruction sequences.
Nested interrupts and the optional dynamic predictor are outside the static build.

## FPGA build and outstanding evidence

Use Quartus Prime Lite 16.1.0.196 with Cyclone V 5CSEMA5F31C6.
Generate the image before synthesis. From the repository root run

```powershell
python assembler/assembler.py tests/programs/test1.asm -o quartus/program.mif --mif
Set-Location quartus
quartus_sh --flow compile cpu
```

Quartus was unavailable on the simulation machine. Check the actual Flow
Summary for ALMs, registers and nonzero block memory bits. Inspect M10K
inference, mixed-port old data and flip-flop GPR implementation. Retain
the Flow Summary screenshot and programming file after a successful build.
