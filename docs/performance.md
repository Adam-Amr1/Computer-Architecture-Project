# Performance log

Resource utilization remains primary, balanced with CPI. No exact ranking formula supplied (Q45). Static-prediction build only (Q49); discussion uses unseen tests (Q48). See README §8 and §10 (Q45–51).

Cycles: first clock after reset release through fetch of actual HLT (Q46), not WB completion. Continue simulation to verify halt/older commits. Count dynamic program instructions, explicit NOPs and SWAP once; exclude bubbles and micro-ops (Q47). Counts below include HLT as a stated convention; confirm with TA if needed. Log actual fetch edges and counting method.

## Static CPU on Cyclone V

Quartus Prime Lite 16.1.0 Build 196, device 5CSEMA5F31C6, top level cpu. The Flow Summary reports 878 ALMs (3%), 806 registers, 67 pins, 262,144 block memory bits (6%) and zero DSP blocks. The Fitter lists two 4096 × 32 copies of one logical memory, each using 16 M10Ks initialized from program.mif.

Compilation succeeded with 21 warnings. TimeQuest used a 1 ns clock without a project SDC. At slow 1100 mV, 85 °C, Fmax was 97.9 MHz, setup slack −9.214 ns and hold slack +0.229 ns. The 1 GHz target failed setup. No 50 MHz timing closure or board operation was verified.

## ModelSim results

See the [corrected run summary](modelsim-results.md) for every case. The two TA programs total 24 cycles for 24 instructions. The [older transcript](modelsim-regression.log) uses IF/ID admission and overcounts by one cycle. Use the corrected RAM fetch counts below.

| Program | First edge | HLT fetch | Cycles | Instructions | CPI |
|---|---:|---:|---:|---:|---:|
| test1 | 1 | 11 | 11 | 11 | 1.000 |
| test2 | 1 | 13 | 13 | 13 | 1.000 |
| datapath | 1 | 34 | 34 | 29 | 1.172 |
| branches | 1 | 47 | 47 | 26 | 1.808 |

Count the rising edge when RAM A samples the HLT address (0x1A for test1,
0x1C for test2). Edge 1 samples the starting PC. Retain the original request
edge across holds, replace it on a new instruction request, and confirm
HLT at EX2 so a flushed instruction cannot terminate measurement.
The change affects simulation accounting only.

Record tool versions, commands, configuration, waveform and Flow Summary evidence for each measured row. If pooling tests, sum cycles / sum dynamic instructions; this is not a known official ranking formula. Independent simple instructions should approach one per cycle; avoid multicycle serialization (Q50).

## Earlier isolated Member 3 simulation

ModelSim 10.5b on 2026-12-17 measured 0, 0, 5 and 2 data stalls for test1,
test2, datapath and stack respectively. The [test driver](member3-report.md)
substitutes for fetch, so these isolated runs alone cannot measure CPU CPI.
