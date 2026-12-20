# Design Changes Since Phase 1

| Date | Change | Reason | Effect on ALMs / CPI |
|---|---|---|---|
| 2026-12-17 | Connected the static controller and IF/ID in cpu.vhd. Keep an accepted external request pending through an older software handler. | Avoid losing the request or blocking the handler. Restart the five-edge drain after RTI. Preserve the public ports and instruction encoding. | [Measured CPI and complete static build](performance.md). Individual area impact was not isolated. |
| 2026-12-17 | Member 3 grouped the connected stages in cpu_core and tied off the missing controller in cpu.vhd. | Test the actual RAM and forwarding paths before fetch is available. No ISA, package or timing changes. | Unmeasured |

## Phase 2 interrupt acceptance and HLT

Revision `7909812` uses `halted` for interrupt acceptance. The controller now records an eligible interrupt even when HLT is still in the pipeline. If an older jump discards HLT, the request survives. If HLT takes effect, the CPU clears the request and ignores further pulses until reset. This prevents a wrong-path HLT from losing a one-cycle interrupt. The earlier implementation checked `halt_busy`, which still controls fetch.

## CPI measurement correction

The original Phase 2 simulation tagged IF/ID admission one edge after RAM
sampled the address. The revised tracker tags the request to match the
README section 8 measurement window. No synthesizable logic changed.
