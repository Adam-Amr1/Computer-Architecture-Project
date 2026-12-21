# Integrated CPU

Run `python sim/integration.py` from the repository root. See [CPU waveforms and verification](../docs/integration.md). The original isolated tests below remain useful for debugging individual stages.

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

On Windows use `py` if `python` is unavailable. Run the following commands
from the repository root in the ModelSim Transcript. Start with no design loaded.
Scenarios 0 and 3 add the debug signals before time advances so their history
is visible without a restart. Scenarios 1 and 2 show the short waveform.

```tcl
do sim/do/run.do test1.mem 1
quit -sim
do sim/do/run.do test2.mem 2
quit -sim
do sim/do/run.do datapath.mem 3
quit -sim
do sim/do/controls.do
quit -sim
do sim/do/hazards.do
```

Use `do sim/do/run.do custom.mem 0` for a straight-line image ending in HLT
without final state comparisons. For checked runs, inspect the Transcript for
assertion failures and the matching PASS message. The expected messages for
the last three cases are `PASS datapath datapath.mem stalls=5`, `PASS controls`
and `PASS hazards`. See [test evidence](../docs/modelsim-results.md).
The integrated regression includes the controls and hazards benches.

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

### First joint checks

1. Confirm Member 1 overrides stall on an older redirect. Decode's stall
   request is combinational and may still be high on a discarded instruction.
   Assert both flush inputs for a taken EX2 branch. Verify a younger SETC
   and store leave flags and memory unchanged.
2. Confirm Member 3 writes the register file on falling edges. Keep both
   destinations, enables and D2 through write-back for SWAP. Drive mem_to_reg
   through EX2/MEM and supply loaded data on mem_wb.wb_data.
3. Run the three images against real RAM starting from M[0]. Check stalls of
   2, 1, 0 and 2 for the directed consumers and confirm OUT after older writes
   finish. Then check CALL/RET and each interrupt vector with an RTI that
   restores flags. Member 1 should record CPI separately from simulation time.
