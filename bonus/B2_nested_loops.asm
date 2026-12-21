# Nested loops with a JC inner back-edge (taken 9 of 10) and a JN outer back-edge (taken 7 of 8). A 2-bit counter keeps predicting taken after each inner-loop exit, so the dynamic build must take fewer cycles than the static build.
# Stop: the final HLT is at address 300.
# Expected final state:
#   R0..R7 = 00000168 0000000A 0000000A 00000000 00000000 00000000 00000000 00000000
#   Z N C  = 1 0 1      SP = 00000FFF
#   OUT.PORT sequence = 00000168, 00000000
#   Instructions executed before the final HLT = 369
.org 0
10
.org 10
LDM R0, 0            # sum
LDM R2, A            # inner loop count
LDM R4, 0
IADD R4, R4, FFF8    # outer counter = -8
JMP 80
.org 80              # outer loop head
LDM R1, 0
JMP 100
.org 100             # inner loop
ADD R0, R0, R1
IADD R1, R1, 1
CMP R1, R2           # C=1 while R1 < 10
JC 100               # inner back-edge: taken 9 of 10
JMP 180
.org 180
IADD R4, R4, 1       # N=1 while the counter is below 0
JN 80                # outer back-edge: taken 7 of 8
JMP 200
.org 200
OUT R0
OUT R4
JMP 300
.org 300
HLT