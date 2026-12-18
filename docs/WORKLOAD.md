# Phase 2 Workload

Only Member 1 is assigned. See the [team file guide](../README.md#team-file-guide) for exact files and line ranges. Each part has one hard topic to defend in the discussion. All three write RTL and test their own work.

## Ownership

| Part | RTL responsibility | Additional deliverables | Hard topic |
|---|---|---|---|
| Member 1 - Adam Amr (control flow) | Fetch, PC/NextPC, IF/ID, reset, HLT, branch decision, global redirect/flush/hold priority, external interrupt pending/drain/active | Control-flow and external-interrupt tests; CPI cycle-counting method | Flushing and interrupt acceptance |
| Member 2 (datapath) | Decode, control unit, ID/EX1, ALU, operand/immediate/D2 selection, CCR and shadow CCR, EX1/EX2, forwarding, load-use detection | ALU, flag and dependency tests; shared testbench, DO scripts and waveform | Forwarding and stalls |
| Member 3 (memory and system) | Register file, unified M10K RAM, SP, EX2 addressing, INT/CALL/RET/RTI stack and vector sequence, EX2/MEM, MEM, WB, OUT, top-level wiring | Memory and stack tests; Quartus project and RAM initialization | RAM timing and interrupt entry/return |

The balance is an estimate, not measured hours. Reassess after M1 and M3 and move tasks if one part is heavier.

## File boundaries and coordination

Shared signals and how to work in parallel: [INTERFACES.md](INTERFACES.md).

- Member 1 owns fetch, branch resolution and global control in the cpu entity of `rtl/top/cpu.vhd`.
- Member 2: `rtl/decode/` (except the register file), `rtl/execute1/`, `rtl/hazards/`, `sim/`.
- Member 3: the register file in `rtl/decode/`, stack/address components and EX2/MEM in `rtl/execute2/`, `rtl/memory/`, `rtl/writeback/`, `quartus/`, and the cpu_core wiring in `rtl/top/cpu.vhd`.
- Use separate files where two members share a folder. Only one RAM instance.
- Members 1 and 3 agree the interrupt, CALL/RET and EX2 signals before coding. Member 1 decides priority over stall requests from Member 2.
- All three approve `rtl/common/cpu_pkg.vhd`, pipeline widths, port names, reset and clock semantics before coding.

## Verification and submission

| Task | Lead | Support |
|---|---|---|
| Testbench, DO scripts, waveform | Member 2 | Others supply signals and tests |
| Official tests and assembler regression | Member 2 | Members 1 and 3 check their cases |
| Quartus, RAM inference, programming file | Member 3 | Everyone investigates their own area cost |
| CPI measurement and performance log | Member 1 | Member 3 records synthesis results |
| Phase 2 report | Each writes their own part | Joint review |

Before the discussion, each member walks the other two through their part.

## Milestones

- [ ] M0: all agree package, stage interfaces, file boundaries and verification conventions.
- [ ] M1: integrate fetch/decode/EX1/MEM/WB and RAM; run test1.asm, including IN/OUT and HLT.
- [ ] M2: run test2.asm, SWAP and forwarding cases.
- [ ] M3: memory/stack, load-use stalls and independent load/store throughput.
- [ ] M4: conditional branches, CALL/RET, INT/RTI and external IRQ, including wrong-path side-effect tests.
- [ ] M5: full static Quartus compilation, M10K evidence, regression and CPI measurements; complete report. Optional predictor only after baseline passes.

## Definition of done

For each component: agreed interfaces, synthesizable code, no unintended latches, directed tests with actual results or explicit tool blockers, review by another member, documented changes and integration checks. For the whole processor: all required ISA/hazards pass, clean waveform, static build and programming file, actual ALM/register/RAM/CPI records. Do not mark a milestone passed based on source inspection alone.
