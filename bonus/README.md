# Optional dynamic branch prediction

Open ArchFinal.mpf from the project root in ModelSim. Run one command at a time in Transcript.

```tcl
do bonus/run.do B1 static
do bonus/run.do B1 dynamic
do bonus/run.do B2 static
do bonus/run.do B2 dynamic
```

Each command replaces the active simulation and checks registers, flags, SP, output sequence and instruction count. Save any waveforms first.

The cpu generic DYNAMIC_PREDICTION defaults to false. When enabled, JZ, JN and JC use a 64-entry, two-bit saturating counter table indexed by the low six bits of the instruction word address. Counters reset to weakly not taken and update when the branch resolves in EX2. Entries can alias. The target comes from the fetched instruction. Prediction and fall-through address travel alongside pipeline instructions. A misprediction redirects fetch and flushes younger instructions. JMP and CALL retain the baseline behavior.

The modified files are rtl/top/cpu.vhd and rtl/execute1/datapath.vhd. The latter applies branch flag clearing before surviving younger flag updates. For ranking, leave DYNAMIC_PREDICTION set to false. The ModelSim commands above select a mode for one run without editing the VHDL.

Cycle counts use the first rising edge after reset as cycle zero and the final HLT fetch request, excluding HLT from the instruction count.

## ModelSim verification

| Case | Static cycles | Dynamic cycles | Instructions |
|---|---:|---:|---:|
| B1 | 434 | 263 | 248 |
| B2 | 663 | 459 | 369 |

All ten official tests passed in both modes. The verification summary is recorded in docs/bonus_prediction.md. C03 took 1453 cycles dynamically versus 1393 statically, so the predictor can increase runtime on other programs.
