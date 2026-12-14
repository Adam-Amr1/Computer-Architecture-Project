# Phase 2 Workload

Suggested split. Swap owners if it suits you better.

| Owner | Area | Components | Instructions to verify |
|---|---|---|---|
| Adam | Front end and control | PC, IF/ID, control unit, branch unit, interrupt, HLT, reset | NOP, HLT, JZ, JN, JC, JMP, CALL, RET, INT, RTI, INTR |
| Amira | Decode and execute | Register file, ID/EX1, ALU, CCR, EX1/EX2, forwarding, load-use stall | SETC, NOT, INC, MOV, SWAP, ADD, SUB, AND, IADD, CMP, SHL, SHR |
| Habiba | Memory and system | RAM (M10K), SP, EX2 addressing, EX2/MEM, MEM/WB, write-back, I/O, do files, Quartus | PUSH, POP, LDD, STD, LDM, IN, OUT |

Shared: top-level integration, testing, report, CPI and ALM checks.

## Milestones
Integrate early: each milestone ends with a working processor on `main`.

- [ ] **M0** Agree on port names and `cpu_pkg.vhd`
- [ ] **M1** One-operand instructions run end to end (`test1.asm`)
- [ ] **M2** Two-operand instructions and forwarding (`test2.asm`)
- [ ] **M3** Memory and stack instructions, load-use stalls
- [ ] **M4** Branches, CALL/RET, interrupts
- [ ] **M5** Quartus compile, reduce ALMs, record CPI, finish report

## Definition of done
- Compiles with no inferred-latch warnings
- Simulated with a do file
- Reviewed by one teammate
