# Performance log

The TA ranks hardware by ALMs and uses registers as a tie-breaker. The official C01–C03 tests use the first rising edge after reset as cycle zero and exclude the final HLT.

| Official case | GHDL cycles | Instructions | CPI |
|---|---:|---:|---:|
| C01 | 866 | 710 | 1.220 |
| C02 | 402 | 233 | 1.725 |
| C03 | 1393 | 527 | 2.643 |

All ten official cases matched in GHDL on 7909812. ModelSim confirmation is pending.

## Static CPU on Cyclone V

Quartus Prime Lite 16.1.0 Build 196, device 5CSEMA5F31C6, top level cpu. The successful 20 December 2026 17:25 build after 7909812 used 12 fewer ALMs than the earlier build (878). The new Flow Summary reports 866 ALMs (3%), 806 registers, 67 pins, 262,144 block memory bits (6%) and zero DSP blocks. The earlier Fitter report lists two 4096 × 32 copies of one logical memory, each using 16 M10Ks initialized from program.mif.

**Earlier build only.** Compilation succeeded with 21 warnings. TimeQuest used a 1 ns clock without a project SDC. At slow 1100 mV, 85 °C, Fmax was 97.9 MHz, setup slack −9.214 ns and hold slack +0.229 ns. The 1 GHz target failed setup. No 50 MHz timing closure or board operation was verified.

## Earlier ModelSim results (internal programs, HLT included)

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
