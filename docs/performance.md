# Performance log

Resource utilization remains primary, balanced with CPI. No exact ranking formula supplied (Q45). Static-prediction build only (Q49); discussion uses unseen tests (Q48). See README §8 and §10 (Q45–51).

Cycles: first clock after reset release through fetch of actual HLT (Q46), not WB completion. Continue simulation to verify halt/older commits. Count dynamic program instructions, explicit NOPs and SWAP once; exclude bubbles and micro-ops (Q47). Counts below include HLT as a stated convention; confirm with TA if needed. Log actual fetch edges and counting method.

| Commit/build | Program | ALMs | Registers | RAM bits | Start edge | HLT fetch edge | Cycles | Dynamic instructions | CPI |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Static CPU | test1 | — | — | — | 1 | 11 | 11 | 11 | 1.000 |
| Static CPU | test2 | — | — | — | 1 | 13 | 13 | 13 | 1.000 |
| Static CPU | datapath | — | — | — | 1 | 34 | 34 | 29 | 1.172 |
| Static CPU | branches | — | — | — | 1 | 47 | 47 | 26 | 1.808 |

The revised results use GHDL 5.0.1 with a temporary simulation RAM loader
and monitors. Both samples together give 24 / 24 = 1.000 CPI. The archived
ModelSim log predates the fix and uses IF/ID admission. Rerun
`python sim/integration.py` to obtain current ModelSim evidence.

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
