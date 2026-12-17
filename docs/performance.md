# Performance log — not yet measured

Resource utilization remains primary, balanced with CPI. No exact ranking formula supplied (Q45). Static-prediction build only (Q49); discussion uses unseen tests (Q48). See README §8 and §10 (Q45–51).

Cycles: first clock after reset release through fetch of actual HLT (Q46), not WB completion. Continue simulation to verify halt/older commits. Count dynamic program instructions, explicit NOPs and SWAP once; exclude bubbles and micro-ops (Q47). Counts below include HLT as a stated convention; confirm with TA if needed. Log actual fetch edges and counting method.

| Commit/build | Program | ALMs | Registers | RAM bits | Start edge | HLT fetch edge | Cycles | Dynamic instructions | CPI |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Not implemented | test1 | — | — | — | — | — | — | 11 (expected) | — |
| Not implemented | test2 | — | — | — | — | — | — | 13 (expected) | — |

Record tool versions, commands, configuration, waveform and Flow Summary evidence for each measured row. If pooling tests, sum cycles / sum dynamic instructions; this is not a known official ranking formula. Independent simple instructions should approach one per cycle; avoid multicycle serialization (Q50).
## Member 3 simulation

ModelSim 10.5b on 2026-12-17 measured 0, 0, 5 and 2 data stalls for test1,
test2, datapath and stack respectively. The [test driver](member3-report.md)
substitutes for fetch, so CPU CPI and synthesis results remain open.
