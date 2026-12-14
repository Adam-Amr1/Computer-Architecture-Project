# Hazards

| Hazard | Solution (Phase 1 design) | Cycle penalty |
|---|---|---|
| Structural (fetch vs data) | Dual-port RAM | 0 |
| ALU data dependency | Forwarding from EX1/EX2, EX2/MEM, MEM/WB | 0 |
| Load-use, next instruction | Stall | 2 |
| Load-use, one instruction between | Stall | 1 |
| Taken branch / JMP / CALL | Flush IF, ID, EX1 | 3 |
| Not-taken branch | None | 0 |
