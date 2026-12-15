# Phase 2 · Decode, execution and data hazards

## Design

Decode extracts the opcode, destination, two source IDs and immediate from
one 32-bit instruction. The decoder marks the operands actually read. For
example, PUSH uses B alone and LDM uses neither source. A zero in an unused
field therefore cannot create a false dependency on R0, which is writable.

ID/EX1 captures register values and source IDs on a rising edge. EX1 selects
the newest available operands, calculates the result and updates permitted
flags. EX1/EX2 carries the result, the second data path (D2), both destinations,
the immediate and the remaining control signals. For LDD and STD the result
is the base register. Member 3 adds the unsigned offset in EX2.

## Read-after-write hazards

An instruction may need a result before its producer writes the register file.
For each operand, the forwarding unit checks enabled destinations in order
from EX1/EX2 to EX2/MEM to MEM/WB. It uses the first match or the value
captured in Decode. Thus two operands can come from different stages.

SWAP writes the old source to Rd and the old destination to Ra via D2.
Both values can be forwarded. In the directed test R1 starts at 5 and R2 at 8.
The SUB immediately after SWAP uses 8 and 5 and produces 3 with no stall.

For LDD and POP, only MEM/WB has the loaded word on a forwarding path.
Decode compares each used source with pending load destinations in ID/EX1
and EX1/EX2. A match requests a hold of PC and IF/ID. The datapath inserts
a NOP into ID/EX1 so older instructions continue toward write-back.

| Producer location at Decode | Dependent instruction | Reason |
|---|---|---|
| ID/EX1 | Wait | The load is still in EX1 |
| EX1/EX2 | Wait | EX2 is issuing the memory request |
| EX2/MEM | Advance | The data will be in MEM/WB when the consumer reaches EX1 |

This gives two stalls, one stall or zero stalls with zero, one or two intervening
independent instructions respectively. The conservative Phase 1 comparator
can still stall on an older load even if a newer writer replaces its result.
Fixed in-order register reads and writes preserve ordering for WAR and WAW.

## Flags and design decisions

The physical bits are C, N, Z from high to low. The Phase 1 table prints
enables in Z, N, C order, so its logical-operation mask 110 becomes 011
in VHDL. SUB and CMP use unsigned borrow. CMP suppresses register writes.
Only IADD sign-extends. Logical shifts use the low five count bits and
preserve carry at effective count zero. These choices follow TA Q2, Q14,
Q17, Q31, Q36, Q38 and Q51.

An older redirect cancels younger flag writes. A taken conditional branch
clears only its tested bit. Interrupt entry copies flags to the shadow
register and RTI restores them. The isolated bench drives these controls
directly. The decoder and datapath retain the Phase 1 architecture.

## Simulation evidence

The first four ModelSim observations come from the team run of commit
`4361155`. Times are simulation end times, unsuitable for CPI measurement.
All register and PC values below are hexadecimal.

| Test | End | ModelSim evidence | GHDL 5.0.1 |
|---|---:|---|---|
| test1 | 161 ns | Waveform shows R0=10000, R1=FFFFFFFF, R2=OUT=12345678, CNZ=110 | PASS |
| test2 | 181 ns | Waveform shows R2 changing from 8 to 4, R3 from 2 to 20, R4=FFFFFFFE, CNZ=000 | PASS |
| directed/datapath | 391 ns | Transcript PASS with five stalls, final R6=R7=0D | PASS |
| tb_controls | 500 ns | Transcript PASS for control and flag assertions | PASS |
| tb_hazards | 12 ns | New isolated forwarding test, ModelSim pending | PASS |

The directed waveform shows three high intervals on stall. The model PC
holds at 1C for two cycles, 1F for one and 26 for two. They correspond to
LDD followed by ADD, LDD with one independent instruction before ADD, and
POP followed by STD. The two-gap case needs no hold. The displayed PC
identifies the next fetch address. The consumer is one word earlier.

The testbench substitutes fetch, register storage, memory and write-back.
Integrated testing must still verify actual memory timing, control redirects,
interrupt acceptance, and the final processor waveform.
