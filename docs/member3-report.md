# Member 3 — Habiba Sayed Bedier

## Implementation

The register file reads two addresses continuously. On the falling edge it
writes WB data to Rd and, for SWAP, D2 to Rd2. R0 works like any register.
Hold reset across both clock edges to reset the pipeline and registers.

In EX2, memory_stage adds the unsigned offset to Result for LDD and STD.
A push writes D2 at SP before decrementing. A pop reads SP+1 and increments.
CALL and INT use the NPC already selected into D2 by EX1. Injected INTR uses
the next unexecuted PC. Port A reads vector 1 for INTR, 2 or 3 for INT.
Member 1 selects vector_addr only on an accepted entry, then redirects to
q_a. RET and RTI use q_b in MEM. Member 1 supplies the flush and flag signals.

Both RAM ports sample addresses on rising edges. The matching EX2/MEM
record selects q_b or Result at the next rising edge. The register file
then writes on the falling edge. OUT captures WB data at the following
rising edge and holds it until another OUT or reset.

## Repeat the ModelSim run

From the repository root in PowerShell, with ModelSim on PATH, run

```powershell
python assembler/assembler.py tests/programs/test1.asm -o test1.mem
python assembler/assembler.py tests/programs/test2.asm -o test2.mem
python assembler/assembler.py tests/programs/directed/datapath.asm -o datapath.mem
python assembler/assembler.py tests/programs/directed/stack.asm -o stack.mem
vsim -c -do "do sim/do/member3.do"
```

On this machine the original executable path gave CreateProcess error 123.
The successful invocation used a temporary junction to that installation.

```powershell
& "$env:TEMP\arch_modelsim_181\win32aloem\vsim.exe" -c -do "do sim/do/member3.do"
```

ModelSim 10.5b, VHDL-93, 2026-12-17. All five checks passed.
Each program checks all eight physical registers, flags, OUT, SP and stalls.

| Case | Data stalls | Coverage |
|---|---:|---|
| test1 | 0 | Writable R0, IN and OUT, flags |
| test2 | 0 | Arithmetic and SWAP |
| datapath | 5 | Forwarding, loads, stores, PUSH and POP |
| stack | 2 | Reset at 40 hex, address wrap, CALL/RET, INT 0 and 1, injected INTR, RTI and wrong-path writes |
| memory edges | N/A | Old data on collision, flush, reset retention, full SP width and falling-edge dual writes |

The harness drives cpu_core with a test-only fetch and redirect model.
It injects an accepted interrupt. External pulse acceptance, priority, drain,
conditional branches and permanent halt still require Member 1 integration.
The cpu entity ties off the missing controller as specified in INTERFACES.md.

## Quartus

Generate the ignored image before opening quartus/cpu.qpf. Replace the
assembly path to change programs. The default test1 image matched all 4096
simulated words. After connecting Member 1, compile from the project folder.

```powershell
python assembler/assembler.py tests/programs/test1.asm -o quartus/program.mif --mif
Set-Location quartus
quartus_sh --flow compile cpu
```

Target Quartus Prime Lite 16.1.0.196, Cyclone V 5CSEMA5F31C6. Quartus was
unavailable locally. The tied-off top permits synthesis to remove idle logic.
After integration check the Flow Summary for nonzero block memory bits,
inspect M10K mapping and mixed-port old data, verify the register file uses
flip-flops and retain the programming file and reports. No FPGA results yet.
