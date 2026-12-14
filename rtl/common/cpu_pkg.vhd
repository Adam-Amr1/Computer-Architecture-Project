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
    -- Pipeline contract (proposed: approve at M0, then change only together)
    subtype reg_id_t is std_logic_vector(2 downto 0);
    subtype imm_t    is std_logic_vector(15 downto 0);
    subtype flags_t  is std_logic_vector(2 downto 0);  -- (2)=C (1)=N (0)=Z

    type ctrl_t is record
        read_a, read_b : std_logic;                     -- ID
        alu_op         : alu_op_t;                      -- EX1
        b_sel          : std_logic_vector(1 downto 0);  -- 00 B, 01 Imm, 10 one, 11 IN
        imm_sign       : std_logic;
        flag_en        : flags_t;                       -- same bit order as flags_t
        set_c, d2_sel  : std_logic;
        branch         : std_logic_vector(2 downto 0);  -- EX2
        sp_op          : std_logic_vector(1 downto 0);  -- 00 EA, 01 push, 10 pop
        mem_read, mem_write, int_entry, hw_int, halt : std_logic;
        ret_pc, restore_ccr, mem_to_reg : std_logic;    -- MEM
        reg_write, reg_write2, out_en   : std_logic;    -- WB
    end record;

    constant CTRL_NOP : ctrl_t := (
        alu_op => "000", b_sel => "00", flag_en => "000",
        branch => "000", sp_op => "00", others => '0');

    type if_id_t is record
        ir, npc : word_t;
    end record;

    type id_ex1_t is record
        ctrl       : ctrl_t;
        a, b, npc  : word_t;
        imm        : imm_t;
        rd, ra, rb : reg_id_t;
    end record;

    type ex1_ex2_t is record
        ctrl       : ctrl_t;
        result, d2 : word_t;
        imm        : imm_t;
        rd, rd2    : reg_id_t;
    end record;

    type ex2_mem_t is record
        ctrl       : ctrl_t;
        result, d2 : word_t;
        rd, rd2    : reg_id_t;
    end record;

    type mem_wb_t is record
        ctrl        : ctrl_t;
        wb_data, d2 : word_t;
        rd, rd2     : reg_id_t;
    end record;

    constant IF_ID_NOP : if_id_t := (others => (others => '0'));
    constant ID_EX1_NOP : id_ex1_t := (
        ctrl => CTRL_NOP, a | b | npc => (others => '0'),
        imm => (others => '0'), rd | ra | rb => "000");
    constant EX1_EX2_NOP : ex1_ex2_t := (
        ctrl => CTRL_NOP, result | d2 => (others => '0'),
        imm => (others => '0'), rd | rd2 => "000");
    constant EX2_MEM_NOP : ex2_mem_t := (
        ctrl => CTRL_NOP, result | d2 => (others => '0'), rd | rd2 => "000");
    constant MEM_WB_NOP : mem_wb_t := (
        ctrl => CTRL_NOP, wb_data | d2 => (others => '0'), rd | rd2 => "000");
end package;

