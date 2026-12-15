# Member 2 simulation

The synthesizable entry point is `rtl/execute1/datapath.vhd`. Compile the four
new RTL files after `cpu_pkg.vhd` in the order shown in `sim/do/compile.do`.
The existing shared package and program encodings are unchanged.

## Run the isolated tests

From the repository root with Python 3.8+ and GHDL on PATH, run
`python3 sim/regression.py`. This builds temporary images and runs VHDL-93.
GHDL 5.0.1 passed the assembler checks, control tests, test1 and test2
(zero data stalls each), and directed/datapath (five data stalls).
The latter checks two stalls for an immediate LDD consumer, one with a gap,
none with two gaps, and two for POP followed by STD.

For ModelSim, first generate the desired image in the repository root.

```sh
python assembler/assembler.py tests/programs/test1.asm -o test1.mem
python assembler/assembler.py tests/programs/test2.asm -o test2.mem
python assembler/assembler.py tests/programs/directed/datapath.asm -o datapath.mem
```

In the ModelSim transcript from the same directory, run one case per session.

```tcl
do sim/do/run.do test1.mem 1
do sim/do/debug.do
```

Use `test2.mem 2` or `datapath.mem 3` for the other cases. Scenario 0 accepts
another straight-line .mem image ending in HLT and skips the final comparisons.
For the separate control tests run `do sim/do/compile.do`, then
`vsim work.tb_controls`, then `run -all`. ModelSim execution is still pending.

## CPU integration

* Member 1 drives if_id, both flushes, flag_kill, flag_clear (C,N,Z mask),
  flag_save and flag_restore. Hold PC and IF/ID on stall unless a higher
  priority redirect wins. The datapath inserts the ID bubble itself.
  Use the live ccr and the id_ex1/ex1_ex2 outputs for control. Supply the
  next unexecuted PC in if_id.npc for injected INTR.
* Member 3 connects rf_addr_a/b to asynchronous register reads, returns
  rf_data_a/b, consumes ex1_ex2, and feeds registered ex2_mem and mem_wb
  back for forwarding. Wire clk, synchronous rst and in_port at the top.
* Keep the testbench models out of Quartus. The straight-line harness models
  fetch, register storage, memory, SP and write-back only for local tests.
  Its PC shows the next model fetch. It rejects branches and interrupts.
  Control tests drive flush and flag signals directly.
* Once cpu.vhd and its RAM loader are available, instantiate the integrated CPU
  in a separate bench. Connect its actual signals to the waveform including
  INTR, add interrupt pulses and control-flow tests, and rerun both samples.
  These isolated results cannot establish CPU correctness, CPI or FPGA usage.
