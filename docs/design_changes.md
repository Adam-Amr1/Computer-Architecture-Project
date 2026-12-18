# Design Changes Since Phase 1

| Date | Change | Reason | Effect on ALMs / CPI |
|---|---|---|---|
| 2026-12-17 | Connected the static controller and IF/ID in cpu.vhd. Keep an accepted external request pending through an older software handler. | Avoid losing the request or blocking the handler. Restart the five-edge drain after RTI. Preserve the public ports and instruction encoding. | [Measured CPI](performance.md), FPGA pending |
| 2026-12-17 | Member 3 grouped the connected stages in cpu_core and tied off the missing controller in cpu.vhd. | Test the actual RAM and forwarding paths before fetch is available. No ISA, package or timing changes. | Unmeasured |
