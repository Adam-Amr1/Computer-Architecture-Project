# Team 8 | Run the processor and find your files

## First run in ModelSim

1. Extract the whole ZIP into a writable folder. Keep the subfolders together.
2. Start ModelSim. Choose **File > Open > Project** and open **ArchFinal.mpf** inside the extracted folder. The project sets the working directory.
3. Click the **Transcript** prompt. Paste the following line and press Enter.

~~~tcl
do demo.do test1
~~~

Wait for **PASS test1**. The first run builds the VHDL library, loads the program and opens the waveform. The ten included programs already have memory images. They require only ModelSim. The reference simulator is ModelSim Intel FPGA Starter Edition 10.5b on Windows.

## Run one command at a time

Wait for the prompt before switching tests. Each command replaces the previous simulation and waveform. The script supplies clock, reset, input and any required interrupt.

| Transcript command | What to show | Expected result |
|---|---|---|
| `do demo.do test1` | Compare raw_A and forwarded_A at 47 ns | OUT = 12345678, zero stalls |
| `do demo.do test2` | Arithmetic, borrow and shifts | R3 = 00000020, R4 = FFFFFFFE |
| `do demo.do datapath` | Both SWAP writes, load-use gaps | Five stalls, OUT = 0000000D |
| `do demo.do loads` | Store and load at hex address 104 | Two stalls, OUT = 2468ACF0 |
| `do demo.do stack` | SP, CALL, RET, vector addresses and RTI | SP returns to 00000FFF, OUT = 0000ABCD |
| `do demo.do branches` | Taken branches, flag clears and loop | R3 = 3 |
| `do demo.do irq` | Pulse during a stall at edge 19 | One external entry, R7 = 1 |
| `do demo.do halt` | Interrupt after halt | PC holds 00001015, OUT = 1 |
| `do demo.do flags` | Signed IADD, carry and borrow | CCR = 110 |
| `do demo.do flush` | Wrong-path flag, store and HLT suppression | R7 = 0, RAM[100 hex] = 0 |

The Transcript reports checks on the eight registers, flags, SP, OUT, halt and interrupt state, accepted IRQs, stalls, executed instruction count and selected RAM values. CPI uses the actual HLT fetch edge. A successful run prints a line like this.

~~~text
PASS test1 | cycles=11 instructions=11 stalls=0 interrupts=0 CPI=1.000
~~~

## Team file guide

Use the **Project** tab to open a VHDL file by name. Line numbers below refer to this ZIP. Adam owns Member 1. Members 2 and 3 are open for the team to assign. Start with the first file for your role.

### Member 1 | Adam Amr | Fetch, branches and processor control

- **rtl/top/cpu.vhd**, entity **cpu** starting at line 55. Lines 63–87 connect the controller to the core. Lines 88–112 resolve EX2 branches, select the flag to clear, detect blocked fetch and decide when an external interrupt can enter.
- **rtl/top/cpu.vhd**, lines 113–143. Trace next_pc, incoming and admit. This implements Fetch and IF/ID. The rtl/fetch folder is reserved.
- **rtl/top/cpu.vhd**, lines 145–187. Follow reset, the PC and IF/ID registers, halt, pending, the five-edge drain and RTI. Lines 189–248 count cycles and instructions for simulation only.
- **Tests:** tests/programs/directed/branches.asm, flush.asm, irq.asm and halt.asm. Use docs/performance.md for CPI. Explain why an older redirect wins over a stall and how the correct return PC survives a pending interrupt.

### Member 2 | Decode, EX1 and data hazards

- **rtl/decode/decoder.vhd** converts opcodes into read enables, ALU selection, branch controls, stack operations and write enables.
- **rtl/execute1/datapath.vhd** connects Decode, forwarding, immediate extension and the ALU. Lines 55–98 register ID/EX1 and EX1/EX2. Lines 100–127 update the CCR and shadow flags.
- **rtl/execute1/alu.vhd** calculates arithmetic and logic results, carry or borrow, sign and zero.
- **rtl/hazards/data_hazards.vhd** selects forwarded A and B independently, checks both SWAP destinations and requests load-use stalls.
- **Tests:** sim/tb/tb_controls.vhd, tb_datapath.vhd and tb_hazards.vhd. Use tests/programs/directed/datapath.asm and flags.asm. Explain why INC can see a preceding LDM immediately but must wait for LDD.

### Member 3 | Memory, stack, write-back and wiring

- **rtl/decode/register_file.vhd** implements R0–R7, asynchronous reads and falling-edge writes. Show the two destinations of SWAP.
- **rtl/memory/unified_ram.vhd** defines one 4096-word RAM. Port A reads instructions or vectors. Port B reads and writes data or the stack on rising edges.
- **rtl/execute2/memory_stage.vhd** selects effective and stack addresses, updates SP, computes vector locations, gates memory access on reset or flush and registers EX2/MEM.
- **rtl/writeback/writeback.vhd** selects the ALU result or q_b for MEM/WB and updates OUT at the end of WB.
- **rtl/top/cpu.vhd**, entity **cpu_core**, lines 7–48. Follow the register file, execution, memory and write-back instances. Review the shared connection to cpu at lines 78–86.
- **Tests:** sim/tb/tb_member3.vhd and tb_memory_edges.vhd, plus tests/programs/directed/stack.asm and loads.asm. Explain why PUSH uses SP, POP uses SP+1 and an older return must suppress a younger RAM write.
- **FPGA:** quartus/cpu.qpf, cpu.qsf and program.mif. Quartus compilation and M10K evidence remain separate from the ModelSim checks.

### Shared files and handoffs

| File | What everyone should know |
|---|---|
| rtl/common/cpu_pkg.vhd | Opcodes, control fields, record types and NOP constants |
| rtl/top/cpu.vhd | Member 1 drives control in cpu. Member 3 connects the datapath in cpu_core. Member 2 requests stalls and receives flush controls through datapath.vhd. |
| demo.do | Program selection, expected values, waveform groups and result checks |
| sim/do/cpu_compile.do | Reads the RTL file order from quartus/cpu.qsf |
| sim/integration.py and sim/do/integration.do | Automated tests including multiple interrupt timings and generated programs |
| assembler/assembler.py | Turns assembly into simulation .mem or Quartus .mif images |
| tests/programs/test1.asm and test2.asm | Official inputs. See tests/expected/results.md for final states |
| docs/INTERFACES.md and docs/integration.md | Pipeline handoffs, interrupt timing and verification details |

Trace one instruction with the whole team. For LDM R0,FFFF in test1, inspect q_a at 17 ns, fetched.ir at 27 ns, result at 37 ns, y.result at 47 ns, m.result at 57 ns, WB_data at 67 ns and R0 at 72 ns. The short waveform names x, y, m and w correspond to ID/EX1, EX1/EX2, EX2/MEM and MEM/WB.

## Troubleshooting and development

- If ModelSim cannot find demo.do, reopen ArchFinal.mpf from the extracted folder. Check `file exists demo.do` in the Transcript. It should print 1.
- An Extended Dataflow license warning can appear in Starter Edition. The Wave window and simulation checks work independently of that tool.
- After editing VHDL, run `quit -sim` once, then rerun the demo to recompile. After editing assembly, regenerate its .mem file. The demo expectations apply to the supplied programs.
- For a custom program or the full Python regression, see docs/integration.md. The simulation clock is a test setting. Actual FPGA timing and resource usage require Quartus.

---

# CMPS301 Team 8 — Six-stage pipelined processor

Cairo University, Faculty of Engineering | Fall 2026 | Phase 2

**Status** The six-stage static CPU runs in ModelSim. Use `python sim/integration.py` from the repository root for the [full regression and waveform instructions](docs/integration.md). [Measured CPI](docs/performance.md) is available for both samples. [Phase 2 report](docs/phase2_report.pdf) · [ModelSim results](docs/modelsim-results.md). Quartus fitted the static CPU with 866 ALMs and 806 registers. The earlier build failed the default 1 GHz setup check. Include the original Flow Summary screenshot separately with the submission.

## 1. Read this before editing anything

Use the actual checked-out repository, not assumptions about a previous version. Read this README, [WORKLOAD](docs/WORKLOAD.md), the relevant source files and the relevant portions of the authoritative PDFs. If a PDF cannot be read, request the relevant pages or use a local PDF text extractor; inspect tables/diagrams visually if extraction is ambiguous.

| Source | Purpose |
|---|---|
| [Project specification](docs/project_specification.pdf) | Mandatory ISA, stages, deliverables, toolchain and grading (pp. 1–5). |
| [TA clarifications](#10-ta-announcement-and-qa-clarifications) | Announcement and Q&A, section 10. Override conflicting wording in the specification. |
| [Submitted Phase 1 report](docs/phase1_report.pdf) | Team baseline, exact encoding, schematic p. 8, pipeline pp. 11–13, controls pp. 13–17, hazards pp. 18–19, expected tests pp. 19–21. |
| [Workload](docs/WORKLOAD.md) | Balanced component ownership, verification responsibilities and integration milestones; confirm assignments together before editing shared files. |
| [Expected test results](tests/expected/results.md) | Architectural reference, not simulation evidence. |

**Precedence:** mandatory specification as clarified by the TA announcement and Q&A (section 10) > approved team design changes > submitted Phase 1 design > current implementation. Report any contradiction instead of silently changing ISA or architecture. Phase 1 changes are permitted if justified and documented (spec p. 5). Do not invent answers to unanswered questions (e.g. Q52 on OUT timing) or a ranking formula.

### Development workflow and change guardrails

1. Identify the requested module/owner and milestone. Inspect `git status --short`, current branch, file tree and existing interfaces (if Git metadata is available). Never overwrite uncommitted teammate work. ZIP snapshots may lack `.git`.
2. Before changing structure, shared interfaces, opcode encodings, memory timing or architectural behavior: check actual usages/imports, top-level wiring, simulation compile order, Quartus file lists and the report/Q&A. Explain why a change is necessary, alternatives and affected files. Obtain team/user agreement for cross-owner/interface/architecture changes; otherwise keep scope local. Do not rename/move files just for style.
3. M0: agree shared package types, control encodings, pipeline records, reset/flush/enable semantics and port names before parallel RTL work. Extend `cpu_pkg.vhd` through coordinated changes; do not create incompatible duplicate packages. Proposed filenames below are not existing interfaces.
4. Implement only the assigned part, using synthesizable VHDL and small reviewable diffs. Prefer `ieee.numeric_std`, explicit widths, complete combinational assignments and clear clocked processes. Use constructs supported by Quartus 16.1 and the chosen ModelSim VHDL mode; do not assume newer features compile. No gated clocks, inferred latches, simulation-only behavior in synthesizable logic, artificial delays or vendor-specific shortcuts without verification.
5. Add directed tests and run available tools. Distinguish source inspection, assembler tests, RTL simulation, and actual FPGA compilation. Never mark a test passed or invent ALM/CPI numbers if tools are unavailable. Preserve exact commands and errors. Do not claim an incomplete processor is working.
6. Review diff, check paths and integration dependencies again, document behavioral changes in `docs/design_changes.md`, hazard updates in `docs/hazards.md`, measured results in `docs/performance.md`. Return changed files, tests actually run, remaining blockers and interface changes. Do not commit/push or perform destructive Git commands unless explicitly requested.

## 2. Repository layout and ownership

```text
assembler/assembler.py       # existing Python assembler
rtl/common/cpu_pkg.vhd       # existing opcode/ALU constants; shared contract
rtl/fetch/                   # reserved, fetch logic lives in rtl/top/cpu.vhd
rtl/decode/                  # opcode decoder, RF, ID/EX1
rtl/execute1/                # ALU, immediate extension, operand/D2 mux, CCR, EX1/EX2
rtl/execute2/                # EA, SP, vector address, EX2/MEM
rtl/memory/                  # unified dual-port RAM
rtl/writeback/               # MEM data selection, MEM/WB, OUT
rtl/hazards/                 # forwarding and load-use detection
rtl/top/                     # CPU integration, global redirect/interrupt/halt arbitration
sim/tb/                      # VHDL testbenches
sim/do/                      # ModelSim compile, run and wave scripts
tests/programs/test1.asm     # official test, unchanged
tests/programs/test2.asm     # official test, unchanged
tests/programs/directed/     # team-created directed tests
tests/expected/results.md    # expected outcomes
quartus/                     # .qpf/.qsf and RAM init configuration
quartus/reports/             # retained Flow Summary screenshots/evidence
docs/                       # sources, workload, changes, hazards, performance
```

The controller and IF/ID register live in `rtl/top/cpu.vhd` alongside the existing core so the ModelSim and Quartus file lists stay compatible. One RAM serves both ports. See [WORKLOAD.md](docs/WORKLOAD.md) for ownership and [INTERFACES.md](docs/INTERFACES.md) for stage connections.

## 3. Non-negotiable architecture and timing

- Six stages, in order: IF -> ID -> EX1 -> EX2 -> MEM -> WB. 32-bit data and instruction words; one word per instruction. Unified word-addressed 4096 x 32 RAM, low 12 address bits. PC and SP remain full 32-bit (Q5,7,15,16). R0 is writable. Eight 32-bit flip-flop GPRs, two asynchronous read ports, two falling-edge write ports (second only for SWAP; Q6,26,27). Pipeline registers rising-edge. No architectural WAR/WAW hazard in this in-order fixed pipeline; ensure SWAP and flags preserve ordering.
- SP reset 00000FFF; GPRs, CCR, shadow CCR, OUT reset zero. RAM retained on reset. PC loaded from M[0], not hardcoded 0x10. CCR[0]=Z, [1]=N, [2]=C, [3]=0. Shadow CCR holds flags throughout handler (Q4). IN.PORT/OUT.PORT 32 bits, RESET/INTR 1 bit.
- RAM rising-edge synchronous read only (Q41), no extra output register: address stable before edge E, q available during E to E+1, captured at E+1. Port A address = NextPC[11:0], qA corresponds to current PC during IF; Port B address/data/enables supplied directly from EX2; qB consumed in MEM. One transaction per edge, mutually exclusive read/write enables on B. Reset suppresses writes. Infer or instantiate one on-chip RAM with concurrent fetch and data access, not flip-flop memory; verify M10K in Quartus. Phase 1 specifies old data for mixed-port same-address read/write; verify actual target behavior and document if configuration must change. Self-modifying code not tested (Q22,25), but ordinary store/load coherence is required.
- Baseline static not-taken; direct jumps resolve EX2; conditional JZ/JN/JC MUST resolve EX2. Early JMP/CALL in ID allowed only as documented optional optimization (Q9). Effective address must be calculated EX2 (Q8). Do not serialize ordinary instructions to save area. Aim for one independent instruction per cycle after pipeline fill.

### Stage contract

| Stage | Main responsibility |
|---|---|
| IF | Select NextPC; issue A read; capture current qA and NPC=PC+1; insert NOP or internal INTR as required. |
| ID | Decode 5-bit opcode, extract fields, read A/B, detect load-use; hold IF/ID or inject bubble when stalled. |
| EX1 | Select newest operands, sign/zero extend immediate, select ALU B, compute Result/flags, D2 and Rd2. Update CCR only when authorized. |
| EX2 | EA=Result+zeroextended Imm, stack address/update, resolve branch, issue B read/write, save CCR on INT/INTR. |
| MEM | Select Result or qB for WB; RET/RTI redirect to qB, RTI restores flags. |
| WB | RF falling-edge write(s); OUT commits once at end of WB; older instructions still commit after HLT. |

Pipeline baseline widths (data + control, Phase 1 pp. 12–13):

| Register | Fields (bits) | Total |
|---|---|---:|
| IF/ID | IR32, NPC32 | 64 |
| ID/EX1 | ctrl27, A32, B32, Imm16, NPC32, Rd/Ra/Rb 3 each | 148 |
| EX1/EX2 | ctrl16, Result32, D2 32, Imm16, Rd/Rd2 3 each | 102 |
| EX2/MEM | ctrl6, Result32, D2 32, Rd/Rd2 3 each | 76 |
| MEM/WB | ctrl3, WBData32, D2 32, Rd/Rd2 3 each | 73 |

Baseline total 463 bits; no valid bit in Phase 1, bubbles all-zero controls and IF/ID NOP. If simulation/CPI instrumentation needs to distinguish explicit NOP from bubbles, use simulation-side bookkeeping or a documented valid-bit change; never count all zero words as real instructions. Reset all fields. Discard consumed controls at each boundary. Do not register RAM B inputs again and accidentally add an extra stage.

## 4. ISA and encoding (keep assembler and RTL consistent)

`[31:27] Opcode | [26:24] Rd | [23:21] Ra | [20:18] Rb | [17:16] 00 | [15:0] Imm`

Numbers in assembly are hexadecimal, including bare raw data words and `.org` addresses. Unused fields zero. Ra/Rb select RF read ports; Rd is primary destination; SWAP Rd2=Ra. Below opcode is hex (5-bit value); d/s/a/b denote register indices, i immediate, t target, k index, off offset. The table is the Phase 1 encoding contract, not a new ISA.

| Op | Hex | Rd | Ra | Rb | Imm | Effect |
|---|---|---|---|---|---|---|
| NOP | 00 | 0 | 0 | 0 | 0 | no state change except sequential PC |
| HLT | 01 | 0 | 0 | 0 | 0 | halt after older operations finish |
| SETC | 02 | 0 | 0 | 0 | 0 | C=1 |
| RET | 03 | 0 | 0 | 0 | 0 | pop PC |
| RTI | 04 | 0 | 0 | 0 | 0 | pop PC, restore CCR |
| NOT d | 05 | d | d | 0 | 0 | bitwise complement |
| INC d | 06 | d | d | 0 | 0 | increment |
| OUT s | 07 | 0 | s | 0 | 0 | OUT=s value |
| IN d | 08 | d | 0 | 0 | 0 | d=IN.PORT |
| MOV d,s | 09 | d | s | 0 | 0 | d=s value |
| SWAP d,s | 0A | d | s | d | 0 | exchange atomically |
| ADD d,a,b | 0B | d | a | b | 0 | d=a+b |
| SUB d,a,b | 0C | d | a | b | 0 | d=a-b |
| AND d,a,b | 0D | d | a | b | 0 | bitwise AND |
| IADD d,s,i | 0E | d | s | 0 | i | d=s+signext(i) |
| LDM d,i | 0F | d | 0 | 0 | i | d=zeroext(i) |
| PUSH s | 10 | 0 | 0 | s | 0 | M[SP]=s; SP-- |
| POP d | 11 | d | 0 | 0 | 0 | SP++; d=M[SP] |
| LDD d,off(s) | 12 | d | s | 0 | off | d=M[s+off] |
| STD s,off(b) | 13 | 0 | b | s | off | M[b+off]=s |
| JZ t | 14 | 0 | 0 | 0 | t | if Z, PC=t, clear Z |
| JN t | 15 | 0 | 0 | 0 | t | if N, PC=t, clear N |
| JC t | 16 | 0 | 0 | 0 | t | if C, PC=t, clear C |
| JMP t | 17 | 0 | 0 | 0 | t | PC=t |
| CALL t | 18 | 0 | 0 | 0 | t | push NPC; PC=t |
| INT k | 19 | 0 | 0 | 0 | k | push NPC; save flags; PC=M[k+2] |
| CMP a,b | 1A | 0 | a | b | 0 | flags from a-b; no write |
| SHL d,i | 1B | d | d | 0 | i | logical left shift |
| SHR d,i | 1C | d | d | 0 | i | logical right shift |
| INTR | 1D | 0 | 0 | 0 | 0 | internal only; push next unexecuted PC; PC=M[1] |
| Reserved | 1E/1F | — | — | — | — | NOP |

INT accepts k=0/1 only. Never assemble INTR mnemonic. NPC for normal instructions is the instruction's own PC+1, not the current global PC; for injected INTR use held next unexecuted PC without increment. IADD alone sign extends; LDM, offsets and jump targets zero extend. Shift count = Imm[4:0] (0–31), high bits ignored (Q38); logical zero fill (Q19). Use full 32-bit PC/SP arithmetic, truncate only physical RAM addresses.

### ALU / flags

ALUOp: 000 PASS A; 001 ADD; 010 SUB; 011 AND; 100 NOT; 101 SHL; 110 SHR; 111 PASS B. All results wrap to 32 bits. Z=result zero; N=result bit31. ADD/IADD/INC C=carry-out; SUB/CMP C=unsigned borrow (A<B), not no-borrow (Q14,17). AND/NOT update Z,N only. Shifts update Z,N and last shifted bit C for n>0 (SHL A[32-n], SHR A[n-1]); n=0 preserves C (Q3,32,51). SETC only changes C. Other non-branch/non-interrupt instructions preserve flags. C is not an arithmetic carry-in (Q33). Avoid invalid indexing at zero shift. `numeric_std` shifts allowed (Q44); avoid iterative multi-cycle shifts.

## 5. Control contract

The decoder produces 29 bits total; ReadA/ReadB used in ID only; remaining 27 travel with instruction. FE mask displayed as **Z,N,C** in Phase 1, not physical CCR bit order (CCR is C,N,Z in descending bit order). Map enables explicitly.

| Group | Signal encodings |
|---|---|
| ID (2) | ReadA, ReadB (source-use indicators) |
| EX1 (11) | ALUOp3; BSel2 (00 FwdB, 01 Imm, 10 constant1, 11 IN); ImmSign1; FlagEn3 (ZNC); SetC1; D2Sel1 (0 FwdB, 1 NPC) |
| EX2 (10) | Branch3 (000 none,001 JZ,010 JN,011 JC,100 unconditional); SPOp2 (00 EA,01 push,10 pop); MemRead1; MemWrite1; Int1; HwInt1; Halt1 |
| MEM (3) | RetPC, RestoreCCR, MemtoReg |
| WB (3) | RegWrite, RegWrite2, OutEn |

Decoder defaults all zero. Table below lists only nonzero controls plus source-use; PASS A, FwdB and EA are encoded zero. `RW`=RegWrite, `RW2`=RegWrite2, `FE`=FlagEn, `MR/MW`=MemRead/Write, `M2R`=MemtoReg. Refer to report pp. 15–16 for original mapping.

| Instruction(s) | Read | ALU / BSel | Other asserted controls |
|---|---|---|---|
| NOP/reserved | — | — | — |
| HLT | — | — | Halt |
| SETC | — | — | SetC |
| RET | — | — | SPOp=10, MR, RetPC |
| RTI | — | — | SPOp=10, MR, RetPC, RestoreCCR |
| NOT | A | NOT | FE=110, RW |
| INC | A | ADD / 10 | FE=111, RW |
| OUT | A | PASS A | OutEn |
| IN | — | PASS B / 11 | RW |
| MOV | A | PASS A | RW |
| SWAP | A+B | PASS A | RW, RW2 (D2=FwdB, Rd2=Ra) |
| ADD/SUB | A+B | ADD/SUB | FE=111, RW |
| AND | A+B | AND | FE=110, RW |
| IADD | A | ADD / 01 | ImmSign, FE=111, RW |
| LDM | — | PASS B / 01 | RW |
| PUSH | B | — | SPOp=01, MW |
| POP | — | — | SPOp=10, MR, M2R, RW |
| LDD | A | PASS A | MR, M2R, RW |
| STD | A+B | PASS A | MW |
| JZ/JN/JC | — | — | Branch=001/010/011 |
| JMP | — | — | Branch=100 |
| CALL | — | — | D2Sel, Branch=100, SPOp=01, MW |
| INT/INTR | — | — | D2Sel, SPOp=01, MW, Int; HwInt only INTR |
| CMP | A+B | SUB | FE=111 |
| SHL/SHR | A | SHL/SHR / 01 | FE=111, RW; mask C if n=0 |

D2 bypasses ALU: store/PUSH data, old destination for SWAP, return address for CALL/INT/INTR. EA adder uses Result=base and raw zeroextended Imm. Address mux 0 EA, 1 old SP, 2 SP+1. Push writes old SP then decrements; pop reads SP+1 and increments at the request edge. MEM mux chooses Result (0) or qB (1). OUT baseline uses PASS A and commits WBData at WB, retaining output until next OUT/reset; Q52 unanswered, document baseline rather than claiming TA confirmation.

## 6. Hazards, redirects and interrupts — correctness-critical

Forward both operands independently, newest enabled matching destination wins. Phase 1 selects 001 EX1/EX2 primary Result, 010 secondary D2, 011 EX2/MEM primary Result, 100 secondary D2, 101 MEM/WB primary WBData, 110 secondary D2, 000 original operand. Compare register IDs and write enables, including R0 and both SWAP destinations. Never forward a load's base-address Result. An immediately dependent load/POP consumer stalls twice, one intervening instruction stalls once, two or more none. Detect in ID against loads in ID/EX1 or EX1/EX2 (`MemtoReg && RegWrite`), only used sources. Hold PC and IF/ID; zero ID/EX1 controls; older stages advance. No assembler NOP insertion (Q40). Conservative Phase 1 detection may stall on an older load overwritten by a newer writer; optimize only with proof and documentation. No unnecessary stall on unused Ra/Rb.

Static not-taken branch resolves EX2: if taken, flush IF, ID, EX1 (3-cycle penalty); target zeroextended Imm. JMP/CALL always taken; conditional checks live CCR and clears only tested bit on taken. Suppress wrong-path EX1 flag writes (including SETC), not just RF writes. Branch decision is control, target is separate Imm wire. RET/RTI/HLT block admission from ID; RET/RTI pop in EX2, redirect qB in MEM. Older MEM return overrides younger EX2 effects, including RAM writes, SP updates, flags, interrupt entry and halt. Flush overrides stall; older instructions commit once.

### Global PC/fetch priority (Phase 1 p. 17)

Highest to lowest: Reset -> LoadVector -> MEM RetPC -> EX2 Taken/Int -> Stall -> Halted/FetchBlock -> Inject -> Pending drain/IntInFlight -> normal. NextPC mux baseline: 0 PC+1, 1 hold PC, 2 direct target, 3 vector location, 4 qA vector contents, 5 qB return. Reset selects address 0 (explicit reset path). IR mux 0 qA, 1 NOP, 2 INTR. On redirect flush younger pipeline controls and prevent their side effects. Stall holds IR and NPC. EX2/MEM normally captures older EX2 operation, except if an older MEM redirect invalidates it; MEM/WB older operations continue. Review simultaneous priorities explicitly rather than assigning competing signals from multiple processes.

CCR priority: reset -> RTI restore -> older taken conditional clear -> non-flushed SETC/masked ALU flags -> hold. For older unconditional redirect or interrupt, suppress all younger EX1 flag writes even if no tested flag is cleared. Shadow CCR only updated at authorized INT/INTR entry, otherwise holds. SP updates only authorized EX2 stack operation. Halted never blocks older WB commits. All side effects suppressed on reset/invalid younger operations.

### Vectors and interrupts

M[0] reset vector, M[1] external interrupt, M[2] INT 0, M[3] INT 1. Vector block output `HwInt ? 1 : Imm+2`; it is an address of a pointer, NOT handler PC. At entry push return PC via D2 on B, decrement SP, save CCR to shadow, set Active, read vector location on A, set LoadVector. Following cycle select qA as handler PC and clear LoadVector; don't decode vector contents as instruction. RTI restores PC from qB and CCR from shadow, clears Active. CALL/RET don't save/restore flags.

External INTR is one-cycle pulse (Q21), latch Pending at rising edge if eligible; instructions admitted through that edge count as older. Block subsequent admission, allow older ID to advance when ready, hold next unadmitted PC. Older taken branch/return redirects still update held PC (Q37). Phase 1 drain counter: 3 bits, five consecutive eligible rising edges while Pending and no stall/redirect/vector/return/FetchBlock; reset count on blocking events. At count five inject internal INTR with NPC=PC; hold fetch while in flight, clear Pending at external entry. Nested/multiple interrupts not required (Q13,20); ignore requests in active handler, halted or HLT-in-flight as permitted Q42. The integrated controller retains a previously accepted request through an older software INT and resumes draining after RTI. New requests during the handler are ignored. Verify no duplicate injection and no deadlock on stalls/redirects. Drain logic must not drop current ID instruction.

HLT: stop admission in ID, set Halted in authorized EX2, allow older MEM/WB to finish, ignore interrupts, hold state until reset; clock continues (Q34,39,42). A wrong-path HLT must not freeze CPU. Reset clears all control state and restarts at vector M[0].

## 7. Build and test workflow

Required target: **Quartus Prime Lite 16.1.0.196, Cyclone V 5CSEMA5F31C6 (DE1-SoC), default compiler settings**, ModelSim, Python 3.8+ for assembler. GHDL optional for portable checks if installed, not a substitute for required ModelSim/Quartus evidence. See [integrated run instructions](docs/integration.md). Plan compile order: common package -> leaf entities -> stage wrappers -> top -> testbench. Track project configuration, DO files and source; ignore generated build products. Generate memory init before compiling or running, keep paths relative and document exact file paths once selected. If a checked-in init file becomes necessary, add a narrow `.gitignore` exception after agreeing path.

Existing commands, from repo root:

```sh
python assembler/assembler.py tests/programs/test1.asm -o test1.mem
python assembler/assembler.py tests/programs/test1.asm -o quartus/program.mif --mif
python assembler/assembler.py tests/programs/test2.asm -o test2.mem
python assembler/assembler.py tests/programs/test2.asm -o test2.mif --mif
```

`.mem` = 4096 lines, 8 hex digits each; `.mif` depth 4096, width 32, hex address/data. `.org` and raw hex words support vectors/data. Unspecified words zero. One-to-one translation; no inserted NOPs, splitting or reordering (Q28,40). Keep assembler opcodes in sync with VHDL package. Test invalid operands and boundary values. Use real program initialization path in both simulation and synthesis; never hardcode official results into CPU/testbench logic. Regression scripts compile all sources, load requested program, reset, initialize all inputs, drive clock/IRQ, stop on completion or timeout and assert results. Clean demo wave: R0–R7, PC, SP, flags, CLK, reset, interrupt, IN.PORT, OUT.PORT; separate debug wave for pipeline/hazard signals.

### Integration gates (do not skip)

- M0 shared interfaces; M1 official test1 (including LDM and I/O); M2 official test2 (ALU/forwarding); M3 memory/stack; M4 branches/returns/interrupts; M5 Quartus/resource/CPI/report. Each implemented gate should simulate before further optimizations.
- Test1: IN=12345678; R0=00010000 R1=FFFFFFFF R2=12345678 R3–R7=0; ZNC=011; SP=FFF; OUT=12345678. 11 program instructions incl. HLT and explicit NOP.
- Test2: R0=5 R1=3 R2=4 R3=20 R4=FFFFFFFE R5=0 R6=1 R7=15; ZNC=000; SP=FFF; OUT=0. 13 program instructions incl. HLT. Values hex. These are expected, not simulated.

Directed cases to implement as self-checking tests (report §7.3 plus integration recommendations):

| Case | Required check |
|---|---|
| IADD 5+FFFF | 4, C=1; signed immediate |
| CMP/SUB borrow | 3-5 -> FFFFFFFE, N=1, C=1; CMP no RF write |
| SHL/SHR 0,1,31,32 | zero count keeps C; high bits ignored; test carry last bit |
| SWAP then SUB | R1=5,R2=8 -> swap -> SUB R3,R1,R2 yields 3; both results forwarded; also same-register swap |
| Multiple producers/R0 | newest enabled writer wins; both operand paths; R0 writable |
| STD/LDD/load-use | base 100, offset4, data12345678 -> M[104], load same; immediate ADD doubles to2468ACF0; 2 stalls baseline |
| Load-use gaps | 1 intervening instruction -> 1 stall; 2 -> 0; unused fields no false match |
| Back-to-back independent loads/stores | no structural serialization; memory coherence |
| PUSH/POP | SP FFF -> FFE -> FFF; recovered value |
| Conditional branches | taken/not taken for Z,N,C; clear only taken tested flag; wrong-path SETC/STD/HLT suppressed |
| CALL/RET | CALL at 10 to40; stack saves11; RET resumes11; SP restored |
| INT0/INT1/RTI | vectors2/3; handler modifies flags; return NPC and original CCR/SP restored |
| External IRQ | pulse while pipeline busy, load stall, branch taken/not taken, RET; verify next unexecuted PC and exactly one push; no wrong-path side effect |
| HLT/reset | older write completes, younger effects suppressed, IRQ ignored, reset restarts and retains memory |
| RAM timing | actual synchronous latency, vector reads, M10K mapping and documented same-address behavior |

## 8. CPI and FPGA ranking — updated TA rules

The TA announcement and Q45–51 (section 10) supersede older resource-only wording (including Q26). Resource utilization remains most important; exact combined scoring formula is unknown. Measure **static-prediction build only** for both CPI and ranking. New test programs at discussion, not just samples. A few load-use, taken-branch, RET/RTI penalties are acceptable; normal independent ALU, load, store should approach throughput one per cycle. Do not confuse six-cycle instruction latency with one-per-cycle steady-state throughput.

**Official CPI window (Q46):** count from first clock after RESET.IN released until HLT is fetched (HLT PC address appears on instruction-memory port), not until HLT commits or last WB. Log the edge numbers, actual fetch address/enable, and HLT detection convention. A speculative wrong-path HLT must not end a test: identify the HLT that belongs to actual execution, and record its fetch edge, even if confirmed later. If cycle-boundary interpretation is disputed, show waveform and confirm with TA rather than silently choosing a different window. Continue simulation beyond measurement to verify older state commits and halt stability. Count dynamic program instructions including explicit NOPs, SWAP once, loop/handler instructions every execution; exclude bubbles/internal micro-ops and raw vector/data words (Q47). Include HLT as a stated counting convention; Q47 does not separately specify it, so confirm if needed. Internal INTR injection is not an assembly instruction; clarify denominator with TA if interrupt benchmarks are used. Simulation-only counters or trace scripts preferred to extra synthesizable area; distinguish real NOP from injected bubbles. CPI = measured cycles / dynamic instruction count. Do not use PC difference on branched programs. For multiple tests record per-test CPI; if combining, report sum cycles / sum instructions as weighted CPI, not an assumed official ranking formula.

Use `docs/performance.md` to log actual commit/build, tools, ALMs, registers, block memory bits, program, edge bounds, cycles, dynamic instructions and CPI. Save Flow Summary screenshots; required nonzero total block memory bits and actual M10K inference. A design must pass all tests to rank; generate programming file. Static build required even if optional dynamic bonus implemented; both versions must pass tests. Dynamic 2-bit counters with target extracted from qA in IF allowed (Q43), no BTB required; keep selectable via generic/constant. Do not implement bonus before baseline works.

### Optimization order (recommendations, not mandates)

Correctness -> full pipeline throughput -> measure ALMs/registers/CPI -> one change at a time -> regression -> compare. First remove unused control/data storage and duplicate logic where safe; use shared combinational arithmetic and efficient mux/shift logic without serializing instructions. Keep single-word ISA, dual-port RAM and single-cycle SWAP baseline. Early unconditional JMP/CALL allowed but optional; a shorter load-use stall via direct qB bypass is a potential documented design change only if timing, hazard priority and synchronous RAM semantics proven. Do not move required conditional branch or EA calculation out of EX2. Never reduce PC/SP to 12 bits or implement GPRs in RAM. No synthesis claims until required tool run.

## 9. Phase 2 submission checklist

- [ ] Complete synthesizable VHDL modules and integrated CPU; all required ISA instructions and hazards verified.
- [x] Assembler and reproducible memory file generation; simulation loads arbitrary supplied program.
- [x] ModelSim DO files, clean wave, expected results and directed regressions; disclose known limitations to TA.
- [ ] Phase 2 report: justified changes since submitted Phase 1 and actual hazard solutions.
- [ ] Quartus static build Flow Summary screenshot, nonzero block memory bits, ALMs/registers, programming file; final version screenshot if different.
- [x] CPI procedure ready for unseen tests; actual cycle/instruction logs, no fabricated metrics.
- [ ] Optional dynamic prediction only if implemented, selectable and both builds tested.

Team: Adam Amr, Amira Elsayed, Habiba Sayed Bedier. Proposed balanced workload and explicit cross-owner boundaries in docs/WORKLOAD.md. Use small feature branches and teammate review; protect main. Keep this README updated when approved interface or design changes occur.

## 10. TA announcement and Q&A clarifications

These override conflicting wording in the specification. Q numbers are the TA's and are cited elsewhere in this README.

### Announcement (Phase 2 ranking)
- The final ranking balances resource utilization and CPI, because many teams lost throughput while optimizing resources.
- At the discussion we run test cases, record total cycles and compute average CPI.
- Resource utilization is still the main factor, but a design that takes many cycles for simple instructions loses points.

### Encoding and ISA
| Q | Answer |
|---|---|
| 1, 12 | Single-word or two-word immediate instructions are both allowed; immediates are 16 bits. We use single-word. |
| 2 | `CMP Rsrc1, Rsrc2` computes Rsrc1 - Rsrc2, updates Z, N, C and writes no register. |
| 3, 19, 32, 51 | SHL/SHR are logical and put the last bit shifted out in C. A shift by 0 leaves C unchanged. |
| 14, 17 | SUB/CMP: C=1 on unsigned borrow (Rsrc1 < Rsrc2). ADD/IADD/INC: C is the carry-out. |
| 16, 18 | Memory is word addressable. Branch target mapping is our choice. |
| 31, 36 | Only IADD sign-extends; LDM zero-extends. |
| 33 | C is never an ALU input; only JC reads it. |
| 35 | A taken JZ/JN/JC clears the tested flag. |
| 38, 44 | Shift amount is the low 5 bits. `numeric_std` shifts are allowed. |

### Hardware and hazards
| Q | Answer |
|---|---|
| 5 | True dual-port RAM is acceptable. Fetch and Memory must see consistent data; document same-address read/write handling. |
| 6, 27 | R0-R7 must be flip-flops (no RAM blocks) and visible in the waveform. 2-read, 2-write is allowed. |
| 7, 15 | PC and SP stay 32 bits; the low 12 bits address memory. SP resets to 00000FFF. |
| 8 | The LDD/STD address must be calculated in EX2. |
| 9 | Resolving JMP/CALL in ID is an allowed, documented optimization. JZ/JN/JC resolve in EX2. |
| 22, 25 | Writing into program space will not be tested. |
| 26 | SWAP may take one or several cycles but must be atomic: the next instruction sees both new values, and hazards with older and newer instructions are still handled. |
| 29, 30 | Static prediction may be taken or not taken, hardcoded and documented. We use not taken. |
| 28, 40 | The assembler is one-to-one: no NOP insertion, reordering or splitting. Load-use stalls are done in hardware. |
| 41 | RAM is read on the rising edge; no falling-edge memory clock. |

### Interrupts and halt
| Q | Answer |
|---|---|
| 4 | Flags are saved in an internal shadow register, not on the stack, held unchanged in the handler and restored by RTI. |
| 13, 20 | Nested or multiple interrupts are not tested. |
| 21 | INTR is a one-cycle pulse; detect the edge or latch it as pending. |
| 34, 39 | After HLT nothing executes and no state changes until reset; older instructions finish. Do not freeze the clock. Interrupts are ignored while halted; reset restarts from M[0]. |
| 37 | The saved return address is the next instruction in program order (the target if an older branch is taken). Flushed instructions do not count. |
| 42 | INTR may be ignored if HLT is already in the pipeline. |

### Ranking, prediction and CPI
| Q | Answer |
|---|---|
| 10 | Resource ranking has 5 ranks, each 1 mark below the previous; with 25 teams, 5 teams per rank. |
| 43 | Dynamic prediction bonus: predicting from the instruction word leaving memory counts as in fetch; no BTB needed. A 2-bit counter table is fine. The static build must stay selectable, and mispredictions flush in EX2. |
| 45, 50 | No exact formula yet; resources come first. RET/RTI, taken jumps and load-use may cost a few cycles; ALU, load and store should run at about 1 CPI. |
| 46 | Cycles run from the first clock after reset release until HLT is fetched. |
| 47 | SWAP counts once; NOPs count; loop and handler instructions count every time; bubbles and micro-ops do not. |
| 48, 49 | CPI is measured on new test programs, on the static-prediction build only. |
| 52 | **Unanswered:** should OUT.PORT hold its value or last one cycle? We hold it. |
