# Team 8 | CMPS301 | Phase 2

[Phase 2 report](docs/phase2_report.pdf) · [Quartus Flow Summary](Quartus_Flow_Summary.png)

## Quartus Prime Lite 16.1
Open quartus/cpu.qpf and start compilation. The top-level entity is cpu.
The static design targets Cyclone V 5CSEMA5F31C6.

## ModelSim
Extract the entire archive. Open ArchFinal.mpf and run one command at a time
in the Transcript from the folder containing ArchFinal.mpf.

```tcl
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
```

The adapted TA script compiles the CPU, loads the selected memory image,
sets up waves and checks results. C01 through C03 also print CPI.
CCR is displayed in C,N,Z order. The assembly headers use Z,N,C.
For a waveform run without automated checks, use do ta/manual.do T01.

Rebuild a memory image from the project root using Python 3
`py assembler/assembler.py ta/T01_alu_flags.asm -o ta/T01.mem`

For another program, assemble it to a new .mem file and adapt a copy of
ta/manual.do to select that image and its required input and run time.

## Optional dynamic prediction

The default remains static. See [bonus instructions](bonus/README.md) and [measured results](docs/bonus_prediction.md). The Phase 2 report includes the bonus comparison in section 4.
