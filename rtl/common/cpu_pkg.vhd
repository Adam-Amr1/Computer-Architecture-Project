library ieee;
use ieee.std_logic_1164.all;

package cpu_pkg is
    subtype word_t   is std_logic_vector(31 downto 0);
    subtype opcode_t is std_logic_vector(4 downto 0);
    subtype alu_op_t is std_logic_vector(2 downto 0);

    -- Instruction: [31:27] op, [26:24] Rd, [23:21] Ra, [20:18] Rb, [15:0] Imm
    constant OP_NOP  : opcode_t := "00000";
    constant OP_HLT  : opcode_t := "00001";
    constant OP_SETC : opcode_t := "00010";
    constant OP_RET  : opcode_t := "00011";
    constant OP_RTI  : opcode_t := "00100";
    constant OP_NOT  : opcode_t := "00101";
    constant OP_INC  : opcode_t := "00110";
    constant OP_OUT  : opcode_t := "00111";
    constant OP_IN   : opcode_t := "01000";
    constant OP_MOV  : opcode_t := "01001";
    constant OP_SWAP : opcode_t := "01010";
    constant OP_ADD  : opcode_t := "01011";
    constant OP_SUB  : opcode_t := "01100";
    constant OP_AND  : opcode_t := "01101";
    constant OP_IADD : opcode_t := "01110";
    constant OP_LDM  : opcode_t := "01111";
    constant OP_PUSH : opcode_t := "10000";
    constant OP_POP  : opcode_t := "10001";
    constant OP_LDD  : opcode_t := "10010";
    constant OP_STD  : opcode_t := "10011";
    constant OP_JZ   : opcode_t := "10100";
    constant OP_JN   : opcode_t := "10101";
    constant OP_JC   : opcode_t := "10110";
    constant OP_JMP  : opcode_t := "10111";
    constant OP_CALL : opcode_t := "11000";
    constant OP_INT  : opcode_t := "11001";
    constant OP_CMP  : opcode_t := "11010";
    constant OP_SHL  : opcode_t := "11011";
    constant OP_SHR  : opcode_t := "11100";
    constant OP_INTR : opcode_t := "11101";  -- hardware injected only

    constant ALU_PASS_A : alu_op_t := "000";
    constant ALU_ADD    : alu_op_t := "001";
    constant ALU_SUB    : alu_op_t := "010";
    constant ALU_AND    : alu_op_t := "011";
    constant ALU_NOT    : alu_op_t := "100";
    constant ALU_SHL    : alu_op_t := "101";
    constant ALU_SHR    : alu_op_t := "110";
    constant ALU_PASS_B : alu_op_t := "111";
end package;
