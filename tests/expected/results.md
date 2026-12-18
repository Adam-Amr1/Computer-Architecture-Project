# Expected Results (Phase 1, section 7, verified in ModelSim)

| Program | Registers | Z N C | SP | OUT |
|---|---|---|---|---|
| test1 (IN = 12345678) | R0=00010000, R1=FFFFFFFF, R2=12345678, R3-R7=0 | 0 1 1 | 00000FFF | 12345678 |
| test2 | R0=5, R1=3, R2=4, R3=20, R4=FFFFFFFE, R5=0, R6=1, R7=15 | 0 0 0 | 00000FFF | 0 |
