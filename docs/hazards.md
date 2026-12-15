# Hazards

| Hazard | Solution (Phase 1 design) | Cycle penalty |
|---|---|---|
| Structural (fetch vs data) | Dual-port RAM | 0 |
| ALU data dependency | Forwarding from EX1/EX2, EX2/MEM, MEM/WB | 0 |
| Load-use, next instruction | Stall | 2 |
| Load-use, one instruction between | Stall | 1 |
| Taken branch / JMP / CALL | Flush IF, ID, EX1 | 3 |
| Not-taken branch | None | 0 |

## Member 2 implementation

`rtl/hazards/data_hazards.vhd` checks each source independently, including R0.
For each operand it tries EX1/EX2, EX2/MEM and MEM/WB in that order, including
both SWAP writes. A load can forward only from MEM/WB. Decode checks used
sources against registered LDD/POP destinations in ID/EX1 and EX1/EX2.
The datapath inserts a bubble while Fetch must hold the consumer. As in
Phase 1, an older pending load can still cause a conservative stall when
a newer writer targets the same register. See `sim/README.md` for tests.
