# 6-Stage Pipelined RISC Processor

CMPS301 Computer Architecture, Fall 2026, Cairo University, Team 8.

32-bit, in-order, Von Neumann processor in VHDL, targeting DE1-SoC (Cyclone V 5CSEMA5F31C6).

```
IF -> ID -> EX1 -> EX2 -> MEM -> WB
```

| Feature | Design |
|---|---|
| Registers | R0-R7 (32-bit), PC, SP (reset FFF), CCR (Z, N, C) |
| Memory | 4096 x 32 dual-port M10K, synchronous read |
| Branches | Static not-taken, resolved in EX2 |
| Data hazards | Forwarding + load-use stall |
| Interrupts | One external INTR, shadow CCR |

## Status
- [x] Phase 1: design report ([docs/phase1_report.pdf](docs/phase1_report.pdf))
- [x] Assembler
- [ ] Phase 2: VHDL implementation ([workload](docs/WORKLOAD.md))

## Layout
| Folder | Contents |
|---|---|
| `rtl/` | VHDL, one folder per stage; `common/` for the package; `top/` for integration |
| `sim/do/` | ModelSim do files |
| `assembler/` | Python assembler |
| `tests/` | Test programs and expected results |
| `quartus/` | Project files and Flow Summary screenshots |
| `docs/` | Reports, workload, design changes, hazards |

## Assembler
```bash
python assembler/assembler.py tests/programs/test1.asm -o test1.mem
python assembler/assembler.py tests/programs/test1.asm -o test1.mif --mif
```
All numbers are hex. `.mem` is one 32-bit word per line (4096 lines); `.mif` is for Quartus RAM initialization.

## Tools
- Quartus Prime Lite 16.1.0.196, default compiler settings
- ModelSim
- Python 3.8+

## Workflow
1. Branch from `main`: `feat/<name>`, e.g. `feat/alu`.
2. Commit small, working changes.
3. Open a pull request; one teammate reviews it.
4. `main` must always compile.

## Team
Adam Amr, Amira Elsayed, Habiba Sayed Bedier
