# Member 2 discussion practice

## Explain your part in 20 seconds

“I handle Decode and Execute 1. Decode tells the CPU what the instruction
uses. EX1 chooses the freshest register values, calculates the result and
updates flags. If a load is too early to forward, I ask Fetch to wait and
send a bubble forward so the load can finish.”

## Ten questions to practise

| TA question | Short answer | Where to point |
|---|---|---|
| Where do your stages fit? | Fetch → **ID → EX1** → EX2 → MEM → WB. I read IF/ID and produce ID/EX1 and EX1/EX2. | datapath.vhd, x and y |
| How does ADD R3,R1,R2 work? | The opcode selects addition. Ra=1 and Rb=2 supply the inputs. Rd=3 travels with the result to WB. | decoder.vhd |
| Why specify which operands are read? | An unused field can look like R0. LDM would stall for a value it never reads. | decoder.vhd, read_a and read_b |
| Why does FFFF mean different things? | IADD treats it as −1. LDM treats it as 65535. | datapath.vhd, immediate |
| What does CNZ=110 mean after CMP 3,5? | Borrow and negative are set. The difference is nonzero. CMP writes no register. | alu.vhd and decoder.vhd |
| Why keep register IDs after reading their values? | EX1 uses the IDs to find newer results produced after Decode. | data_hazards.vhd, bypass |
| Which result wins if three instructions write R1? | The newest enabled matching writer wins. A load must wait until its data is available. | tb_hazards.vhd |
| Why does a load need two stalls? | Its first two result paths contain the base, not the loaded word. After two bubbles the consumer gets the word from WB. | datapath waveform, stall |
| What does the testbench replace? | It supplies temporary Fetch, memory, register file and write-back logic. The DO files compile, load, display signals and run tests. | tb_datapath.vhd and run.do |
| What if a taken branch coincides with a stall? | Member 1 redirects fetch and flushes younger instructions. My logic clears the affected pipeline registers and blocks wrong-path flags. | datapath.vhd, flush and flag inputs |

## Practise with the Wave window

1. Run scenario 3 using [the simulation steps](../sim/README.md). Count rising
   edges while stall is high. You should count 2, 1 and 2. Explain why
   the PC stays fixed while older instructions advance.
2. Find the SWAP followed by SUB. Read dut/a and dut/b while the subtraction
   is in EX1. The operands are 8 and 5. The result is 3. D2 carries the
   second SWAP value. The register file writes both destinations later.
3. Run controls.do. Compare flags and shadow across save and restore. Point
   out that the test supplies these pulses. Interrupt detection belongs to
   Member 1 and saving the return address belongs to Member 3.

## Mock discussion

Try answering before checking the explanation.

**Why can POP followed by STD stall even though STD writes no register?**

STD reads the value it stores from source B. If POP is producing that
value, the store must wait. Otherwise it could write stale data into RAM.

**What happens if the shift immediate is 20 hexadecimal?**

It equals 32 decimal. The low five bits are zero, so the value and carry
stay unchanged. The ALU still computes N and Z from the result.

**Can we claim CPI from the 391 ns run?**

No. It includes testbench reset and draining and uses a temporary fetch
model. The TA window ends when the real program's HLT is fetched.
