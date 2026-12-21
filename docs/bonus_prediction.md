# Optional dynamic branch prediction

The default CPU generic `DYNAMIC_PREDICTION` is false. Set it to true for the optional simulation. The original static ranking build and its Quartus measurements remain the reference.

The predictor uses 64 directly indexed two-bit saturating counters. The low six bits of the instruction word address select the counter, which resets to weakly not taken. JZ, JN and JC predict from the counter's high bit. The fetched instruction supplies the target. JMP and CALL retain their existing behavior. Prediction and fall-through metadata follow the instruction through the pipeline. EX2 updates the counter and redirects and flushes younger work on a mismatch. Different addresses can share an entry.

| Test | Static cycles | Dynamic cycles | Instructions | Static CPI | Dynamic CPI |
|---|---:|---:|---:|---:|---:|
| B1 | 434 | 263 | 248 | 1.7500 | 1.0605 |
| B2 | 663 | 459 | 369 | 1.7967 | 1.2439 |

ModelSim 10.5b verified the final registers, flags, SP, output sequences and instruction counts for both bonus cases. The ten official tests also passed in both modes. Cycles use the final HLT fetch request with the first post-reset rising edge as cycle zero. The instruction count excludes HLT.

Run from the project root with `do bonus/run.do B1 static`, `do bonus/run.do B1 dynamic`, and the corresponding B2 commands. The dynamic version took 1453 cycles on C03 versus 1393 in static mode. No Quartus resource or timing result is claimed for the bonus version.
