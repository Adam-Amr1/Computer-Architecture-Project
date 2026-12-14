# Phase 2 Workload

Proposed balanced ownership for Adam, Amira and Habiba. Confirm together before starting. Balance by implementation complexity, debugging, verification and integration, not by instruction count or number of files. All three implement RTL and test their own work.

## Ownership

| Owner | Primary RTL responsibility | Additional deliverables | Estimated relative effort |
|---|---|---|---|
| Adam | Fetch, PC/NextPC, IF/ID, branch decision and vector selection in EX2, global redirect/flush/hold arbitration, interrupt pending/drain/active, reset and HLT | Control-flow/interrupt directed tests; hazard and control-flow report sections | 33% |
| Amira | Decode, opcode control unit, register file, ID/EX1, EX1 ALU/operand selection/immediate extension/D2, CCR including shadow and restore logic, EX1/EX2, forwarding and load-use detection | ALU, SWAP, flag and dependency directed tests; assembler encoding regression; datapath/control documentation | 34% |
| Habiba | EX2 effective address, SP, address selection and memory request logic, EX2/MEM, unified M10K RAM, MEM and WB, MEM/WB, OUT register and top-level data wiring | Memory/stack tests, Quartus project and RAM initialization configuration; memory and synthesis documentation | 33% |

These percentages are planning estimates, not measured hours. Reassess after M1 and M3; transfer verification or integration tasks if actual effort differs. Do not count already existing assembler/package as new implementation credit.

## File boundaries and coordination

- Adam owns `rtl/fetch/`, the branch/vector component(s) in `rtl/execute2/`, and global control/interrupt component(s) in `rtl/top/`.
- Amira owns `rtl/decode/`, `rtl/execute1/` and `rtl/hazards/` (forwarding and load-use request). The global arbiter owned by Adam decides priority over stall requests. Amira implements CCR storage and priority using Adam's redirect/interrupt/restore signals.
- Habiba owns memory/stack component(s) and EX2/MEM in `rtl/execute2/`, `rtl/memory/`, `rtl/writeback/`, and top-level `cpu.vhd` integration. Adam and Habiba agree EX2 and top interfaces at M0; do not edit each other's files independently. Split EX2 into separate branch/vector and address/stack files, or agree a single wrapper owner. Only one RAM instance.
- All three approve `rtl/common/cpu_pkg.vhd`, pipeline interface widths, port names, reset and clock semantics before coding. Habiba integrates agreed interfaces; each owner fixes their own integration failures. Shared changes require coordination.

## Verification and submission ownership

| Task | Lead | Review/support |
|---|---|---|
| Shared testbench, compile/run DO scripts and clean waveform | Adam | Amira and Habiba supply stage signals and tests |
| Official tests, assembler regression and directed arithmetic/hazard tests | Amira | Adam checks control cases; Habiba checks memory cases |
| Quartus project, RAM inference and programming file | Habiba | Everyone runs agreed static build and investigates their own area costs |
| CPI measurement and performance log | Adam (cycle/trace method), Amira (instruction-count and regression checks), Habiba (synthesis records) | Joint sign-off |
| Phase 2 report | Each writes their own architecture changes, hazards and test evidence | Joint final editing and review |

Every owner contributes directed tests and expected outcomes, runs them when tools are available, and reviews one teammate's changes. No one is solely responsible for testing, reporting or all integration debugging. If the testbench/Quartus workload becomes larger than expected, redistribute tasks rather than silently overloading one member.

## Milestones

- [ ] M0: all agree package, stage interfaces, file boundaries and verification conventions.
- [ ] M1: integrate fetch/decode/EX1/MEM/WB and RAM; run test1.asm, including IN/OUT and HLT.
- [ ] M2: run test2.asm, SWAP and forwarding cases.
- [ ] M3: memory/stack, load-use stalls and independent load/store throughput.
- [ ] M4: conditional branches, CALL/RET, INT/RTI and external IRQ, including wrong-path side-effect tests.
- [ ] M5: full static Quartus compilation, M10K evidence, regression and CPI measurements; complete report. Optional predictor only after baseline passes.

## Definition of done

For each component: agreed interfaces, synthesizable code, no unintended latches, directed tests with actual results or explicit tool blockers, review by another member, documented changes and integration checks. For the whole processor: all required ISA/hazards pass, clean waveform, static build and programming file, actual ALM/register/RAM/CPI records. Do not mark a milestone passed based on source inspection alone.
