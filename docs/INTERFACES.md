# Interfaces Between Members (proposed, approve at M0)

Records are in [`rtl/common/cpu_pkg.vhd`](../rtl/common/cpu_pkg.vhd). Once approved, each member can build and test alone by driving the others' signals from a testbench.

## Conventions
- One clock `clk`, rising edge; only the register file writes on the falling edge.
- `rst` is active high and synchronous.
- Each pipeline register has one owner. `flush` loads the NOP constant and wins over `stall`.
- Unused record fields are left for synthesis to remove; check the ALM report.

## Pipeline registers
| Register | Written by | Read by |
|---|---|---|
| `if_id_t` | Member 1 | Member 2 |
| `id_ex1_t` | Member 2 | Member 2; Member 1 (fetch block) |
| `ex1_ex2_t` | Member 2 | Members 1 and 3; Member 2 (forwarding) |
| `ex2_mem_t` | Member 3 | Member 3; Members 1 and 2 |
| `mem_wb_t` | Member 3 | Members 2 and 3 |

## Signals
| Signal | From -> To | Meaning |
|---|---|---|
| `stall` | 2 -> 1 | Load-use: hold PC and IF/ID |
| `ccr` (`flags_t`) | 2 -> 1 | Current flags for branch decision |
| `flush_id_ex1`, `flush_ex1_ex2` | 1 -> 2 | Load NOP |
| `flush_ex2_mem` | 1 -> 3 | Load NOP (return in MEM) |
| `flag_kill` | 1 -> 2 | Block flag writes from EX1 |
| `flag_clear` (`flags_t`) | 1 -> 2 | Flag tested by a taken branch |
| `flag_save`, `flag_restore` | 1 -> 2 | Interrupt entry, RTI |
| `addr_a` (12), `q_a` (32) | 1 -> 3, 3 -> 1 | Instruction and vector port |
| `vector_addr` (12) | 3 -> 1 | INT / INTR vector location |
| `q_b` (32) | 3 -> 1 | Return address for RET/RTI |
| `rf_addr_a/b`, `rf_data_a/b` | 2 -> 3, 3 -> 2 | Register file read (IDs 3 bits, data 32) |

`in_port` goes to Member 2 (EX1); `out_port` comes from Member 3.

## Working alone
| Member | Test alone with |
|---|---|
| 1 | A small fake instruction memory; force `stall`, `ccr` and `ex1_ex2_t` |
| 2 | Hand-made `if_id_t`; force later records to check forwarding |
| 3 | Hand-made `ex1_ex2_t` records for loads, stores, stack and write-back |

## Order
1. M0 (together): approve this file and the package.
2. Each member builds and unit-tests their part on a `feat/` branch.
3. `cpu` connects the real controller to `cpu_core`. The isolated Member 3 bench can still drive the core independently.
4. Merge small pieces often, following the milestones in [WORKLOAD](WORKLOAD.md).
