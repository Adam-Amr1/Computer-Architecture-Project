.org 0
10
.org 10
LDM R1,5
LDM R2,8
SWAP R1,R2
SUB R3,R1,R2       # 3, both SWAP outputs bypassed
SWAP R3,R3
LDM R0,100
LDM R4,1
INC R4
INC R4             # newest R4 = 3
STD R4,4(R0)
LDD R5,4(R0)
ADD R6,R5,R5       # 6, two stalls
LDD R5,4(R0)
INC R6
ADD R6,R6,R5       # A from EX2, B from WB, one stall
LDD R5,4(R0)
NOP
NOP
ADD R6,R6,R5       # 13 decimal, no stall
PUSH R6
POP R7
STD R7,5(R0)       # data uses B, two stalls
LDD R0,5(R0)
LDM R4,FFFF        # unused A/B fields match R0, no stall
IADD R1,R2,FFFF    # 4, carry set
AND R2,R1,R1       # carry preserved
SHL R2,20          # shift by 32 preserves carry
OUT R0
HLT
