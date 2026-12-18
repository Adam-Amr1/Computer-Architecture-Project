# ModelSim regression results

Summary of the team’s post-correction run of `py sim/integration.py`. The assembler checks, 10 isolated simulations and 44 integrated CPU runs passed. The transcript ended with `PASS integrated regression`. See [measurement method](performance.md).

Isolated checks covered controls, hazards, memory edges, three datapath runs (test1, test2, datapath) and four stage tests (test1, test2, datapath, stack).

| CPU case | Cycles | Instructions | Stalls | Interrupts | CPI |
|---|---:|---:|---:|---:|---:|
| test1 | 11 | 11 | 0 | 0 | 1.000 |
| test2 | 13 | 13 | 0 | 0 | 1.000 |
| datapath | 34 | 29 | 5 | 0 | 1.172 |
| stack | 59 | 20 | 2 | 1 | 2.950 |
| branches | 47 | 26 | 0 | 0 | 1.808 |
| flush | 25 | 12 | 0 | 0 | 2.083 |
| loads | 9 | 7 | 2 | 0 | 1.286 |
| flags | 19 | 10 | 0 | 0 | 1.900 |
| irq-0 | 51 | 23 | 2 | 0 | 2.217 |
| irq-2 | 67 | 25 | 2 | 1 | 2.680 |
| irq-6 | 67 | 25 | 2 | 1 | 2.680 |
| irq-11 | 67 | 25 | 2 | 1 | 2.680 |
| irq-14 | 67 | 25 | 2 | 1 | 2.680 |
| irq-19 | 67 | 25 | 2 | 1 | 2.680 |
| irq-22 | 67 | 25 | 2 | 1 | 2.680 |
| irq-25 | 67 | 25 | 2 | 1 | 2.680 |
| irq-26 | 67 | 25 | 2 | 1 | 2.680 |
| irq-30 | 67 | 25 | 2 | 1 | 2.680 |
| irq-32 | 67 | 25 | 2 | 1 | 2.680 |
| irq-36 | 51 | 23 | 2 | 0 | 2.217 |
| irq-53 | 51 | 23 | 2 | 0 | 2.217 |
| irq-65 | 51 | 23 | 2 | 0 | 2.217 |
| halt | 5 | 5 | 0 | 0 | 1.000 |
| restart | 5 | 5 | 0 | 0 | 1.000 |
| SHL0 | 5 | 5 | 0 | 0 | 1.000 |
| SHL1 | 5 | 5 | 0 | 0 | 1.000 |
| SHL31 | 5 | 5 | 0 | 0 | 1.000 |
| SHL32 | 5 | 5 | 0 | 0 | 1.000 |
| SHR0 | 5 | 5 | 0 | 0 | 1.000 |
| SHR1 | 5 | 5 | 0 | 0 | 1.000 |
| SHR31 | 5 | 5 | 0 | 0 | 1.000 |
| SHR32 | 5 | 5 | 0 | 0 | 1.000 |
| mixed0 | 133 | 130 | 3 | 0 | 1.023 |
| mixed1 | 135 | 130 | 5 | 0 | 1.038 |
| mixed2 | 136 | 130 | 6 | 0 | 1.046 |
| mixed3 | 145 | 130 | 15 | 0 | 1.115 |
| mixed4 | 132 | 130 | 2 | 0 | 1.015 |
| mixed5 | 137 | 130 | 7 | 0 | 1.054 |
| mixed6 | 136 | 130 | 6 | 0 | 1.046 |
| mixed7 | 144 | 130 | 14 | 0 | 1.108 |
| mixed8 | 135 | 130 | 5 | 0 | 1.038 |
| mixed9 | 138 | 130 | 8 | 0 | 1.062 |
| mixed10 | 133 | 130 | 3 | 0 | 1.023 |
| mixed11 | 135 | 130 | 5 | 0 | 1.038 |
