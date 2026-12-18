# Performance log

Resource utilization remains primary, balanced with CPI. No exact ranking formula supplied (Q45). Static-prediction build only (Q49); discussion uses unseen tests (Q48). See README §8 and §10 (Q45–51).

Cycles: first clock after reset release through fetch of actual HLT (Q46), not WB completion. Continue simulation to verify halt/older commits. Count dynamic program instructions, explicit NOPs and SWAP once; exclude bubbles and micro-ops (Q47). Counts below include HLT as a stated convention; confirm with TA if needed. Log actual fetch edges and counting method.

| Commit/build | Program | ALMs | Registers | RAM bits | Start edge | HLT fetch edge | Cycles | Dynamic instructions | CPI |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Static CPU | test1 | — | — | — | 1 | 12 | 12 | 11 | 1.091 |
| Static CPU | test2 | — | — | — | 1 | 14 | 14 | 13 | 1.077 |
| Static CPU | datapath | — | — | — | 1 | 35 | 35 | 29 | 1.207 |
| Static CPU | branches | — | — | — | 1 | 48 | 48 | 26 | 1.846 |

ModelSim 10.5b, VHDL-93, 2026-12-17. Run `python sim/integration.py`.
Edge 1 selects the reset vector contents. The fetch edge is the rising edge
admitting the instruction from RAM into IF/ID. The simulation-only tracker
keeps that edge through stalls and discards redirected instructions before
counting at EX2. For both official samples together, 26 / 24 = 1.083 CPI.
See [integration notes](integration.md) for test configuration.

Record tool versions, commands, configuration, waveform and Flow Summary evidence for each measured row. If pooling tests, sum cycles / sum dynamic instructions; this is not a known official ranking formula. Independent simple instructions should approach one per cycle; avoid multicycle serialization (Q50).

## Earlier isolated Member 3 simulation

ModelSim 10.5b on 2026-12-17 measured 0, 0, 5 and 2 data stalls for test1,
test2, datapath and stack respectively. The [test driver](member3-report.md)
substitutes for fetch, so these isolated runs alone cannot measure CPU CPI.
