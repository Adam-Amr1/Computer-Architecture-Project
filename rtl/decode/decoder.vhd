library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity decoder is
    port (op : in opcode_t; ctrl : out ctrl_t);
end entity;

architecture rtl of decoder is
begin
    process(op)
        variable c : ctrl_t;
    begin
        -- Start with all writes off. Each opcode enables only what it needs.
        c := CTRL_NOP;
        case op is
            when OP_HLT => c.halt := '1';
            when OP_SETC => c.set_c := '1';
            when OP_RET | OP_RTI =>
                c.sp_op := "10";
                c.mem_read := '1';
                c.ret_pc := '1';
                if op = OP_RTI then c.restore_ccr := '1'; end if;
            when OP_NOT | OP_INC | OP_SHL | OP_SHR =>
                c.read_a := '1';
                c.reg_write := '1';
                c.flag_en := "111";
                if op = OP_NOT then
                    c.alu_op := ALU_NOT;
                    c.flag_en := "011"; -- physical order C,N,Z
                elsif op = OP_INC then
                    -- INC reuses the adder with B set to 1.
                    c.alu_op := ALU_ADD;
                    c.b_sel := "10";
                else
                    c.b_sel := "01";
                    if op = OP_SHL then c.alu_op := ALU_SHL;
                    else c.alu_op := ALU_SHR;
                    end if;
                end if;
            when OP_OUT =>
                c.read_a := '1';
                c.out_en := '1';
            -- IN and LDM pass the input port or immediate straight through the ALU.
            when OP_IN | OP_LDM =>
                c.alu_op := ALU_PASS_B;
                c.reg_write := '1';
                if op = OP_IN then c.b_sel := "11";
                else c.b_sel := "01";
                end if;
            when OP_MOV | OP_SWAP =>
                c.read_a := '1';
                c.reg_write := '1';
                -- SWAP forwards both results and exchanges the register names at WB.
                if op = OP_SWAP then
                    c.read_b := '1';
                    c.reg_write2 := '1';
                end if;
            when OP_ADD | OP_SUB | OP_AND | OP_CMP | OP_IADD =>
                c.read_a := '1';
                c.read_b := '1';
                c.reg_write := '1';
                c.flag_en := "111";
                case op is
                    when OP_AND =>
                        c.alu_op := ALU_AND;
                        -- 011 updates N and Z while keeping the old carry.
                        c.flag_en := "011";
                    when OP_CMP | OP_SUB =>
                        c.alu_op := ALU_SUB;
                        -- CMP subtracts like SUB but saves only the flags.
                        if op = OP_CMP then c.reg_write := '0'; end if;
                    when others =>
                        c.alu_op := ALU_ADD;
                        if op = OP_IADD then
                            -- IADD uses a signed immediate. Ignore Rb to avoid a false stall.
                            c.read_b := '0';
                            c.b_sel := "01";
                            c.imm_sign := '1';
                        end if;
                end case;
            when OP_PUSH | OP_STD =>
                c.read_b := '1';
                c.mem_write := '1';
                if op = OP_PUSH then c.sp_op := "01";
                else c.read_a := '1';
                end if;
            when OP_POP | OP_LDD =>
                c.mem_read := '1';
                c.mem_to_reg := '1';
                c.reg_write := '1';
                if op = OP_POP then c.sp_op := "10";
                else c.read_a := '1';
                end if;
            -- Decode selects the branch type. EX2 checks the flags.
            when OP_JZ => c.branch := "001";
            when OP_JN => c.branch := "010";
            when OP_JC => c.branch := "011";
            when OP_JMP => c.branch := "100";
            when OP_CALL | OP_INT | OP_INTR =>
                c.d2_sel := '1';
                c.sp_op := "01";
                c.mem_write := '1';
                if op = OP_CALL then
                    c.branch := "100";
                else
                    c.int_entry := '1';
                    if op = OP_INTR then c.hw_int := '1'; end if;
                end if;
            when others => null; -- NOP and reserved encodings
        end case;
        ctrl <= c;
    end process;
end architecture;
