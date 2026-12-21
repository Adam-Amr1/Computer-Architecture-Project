# Hazards

| Hazard | Solution (Phase 1 design) | Cycle penalty |
|---|---|---|
| Structural (fetch vs data) | Dual-port RAM | 0 |
| ALU data dependency | Forwarding from EX1/EX2, EX2/MEM, MEM/WB | 0 |
| Load-use, next instruction | Stall | 2 |
| Load-use, one instruction between | Stall | 1 |
| Taken branch / JMP / CALL | Flush IF, ID, EX1 | 3 |
| Not-taken branch | None | 0 |

## Integrated control hazards

The controller in cpu.vhd gives MEM return priority over EX2. Both redirects
discard younger IF, ID and EX1 work including flag changes. Only a MEM
return cancels the current EX2 memory and SP update. This lets CALL push
its own return address. Redirects override load stalls. Otherwise a stall
holds PC, instruction and NPC together while older instructions advance.
RET, RTI and HLT block admission from ID. A wrong-path HLT can be flushed.

An eligible external pulse latches pending. The instruction admitted on the
pulse edge is older. Hold the next PC and count five consecutive unblocked
edges before injecting INTR with that PC. Stalls and redirects restart the
count. An older transfer updates the saved PC before injection. A software
handler can finish while an earlier external request remains pending.
New requests in a handler or during halt are ignored. The [integrated
tests](integration.md) check both deferred and ignored requests.

## Member 2 implementation

`rtl/hazards/data_hazards.vhd` checks each source independently, including R0.
For each operand it tries EX1/EX2, EX2/MEM and MEM/WB in that order, including
both SWAP writes. A load can forward only from MEM/WB. Decode checks used
sources against registered LDD/POP destinations in ID/EX1 and EX1/EX2.
The datapath inserts a bubble while Fetch must hold the consumer. As in
Phase 1, an older pending load can still cause a conservative stall when
a newer writer targets the same register. See `sim/README.md` for tests.

## Member 3 implementation

Port A reads the previous word on a simultaneous port B write to the same
address in RTL. A subsequent load sees the new word. Reset preserves RAM.
An older MEM return must drive flush_ex2_mem to cancel the younger B access,
SP update and EX2/MEM record. Older WB operations still commit. Both SWAP
destinations reach the register file on the same falling edge.
See [Member 3 tests](../sim/tb/tb_member3.vhd) for coverage and FPGA checks.
