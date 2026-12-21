# A loop whose back-edge is a conditional JC, taken 59 times out of 60. Run it with the predictor off (static) and on (dynamic); the dynamic build must take fewer cycles.
# Stop: the final HLT is at address 300.
# Expected final state:
#   R0..R7 = 0000003C 0000003C 00000000 000006EA 00000000 00000000 00000000 00000000
#   Z N C  = 1 0 0      SP = 00000FFF
#   OUT.PORT sequence = 000006EA, 0000003C
#   Instructions executed before the final HLT = 248
.org 0
10
.org 10
LDM R0, 0
LDM R1, 3C
LDM R3, 0
JMP 80
.org 80
ADD R3, R3, R0
IADD R0, R0, 1
CMP R0, R1           # C=1 while R0 < 60
JC 80                # backward conditional branch: taken 59 times, not taken once
JMP 100
.org 100
OUT R3
OUT R0
JMP 300
.org 300
HLT