# Design Changes Since Phase 1

| Date | Change | Reason | Effect on ALMs / CPI |
|---|---|---|---|
| 2026-12-17 | Connected the static controller and IF/ID in cpu.vhd. Keep an accepted external request pending through an older software handler. | Avoid losing the request or blocking the handler. Restart the five-edge drain after RTI. Preserve the public ports and instruction encoding. | [Measured CPI and complete static build](performance.md). Individual area impact was not isolated. |
| 2026-12-17 | Member 3 grouped the connected stages in cpu_core and tied off the missing controller in cpu.vhd. | Test the actual RAM and forwarding paths before fetch is available. No ISA, package or timing changes. | Unmeasured |

## Phase 2 interrupt acceptance and HLT

Phase 1 gave HLT priority only if it survived an older redirect. In Phase 2,
`halt_busy` blocks **new** external requests as soon as HLT is in ID, EX1
or EX2, and while halted. This uses one early check and avoids starting
a drain while a halt is being resolved. Permanent halt still requires a
surviving HLT. An older redirect can discard HLT, but a one-cycle pulse
during that window can be lost. For example, an IRQ coincident with a JMP
flushing a younger HLT is ignored. Q42 permits ignoring INTR with HLT in
the pipeline. Applying this to a speculative HLT is a design interpretation,
not an explicit TA ruling. This review retained the existing hardware.

## CPI measurement correction

The original Phase 2 simulation tagged IF/ID admission one edge after RAM
sampled the address. The revised tracker tags the request to match the
README section 8 measurement window. No synthesizable logic changed.
