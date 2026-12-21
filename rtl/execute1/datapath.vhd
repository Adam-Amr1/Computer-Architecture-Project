library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- ID and EX1, including their outgoing pipeline registers.
entity datapath is
    port (
        clk, rst : in std_logic;
        if_id : in if_id_t;
        rf_data_a, rf_data_b, in_port : in word_t;
        ex2_mem : in ex2_mem_t;
        mem_wb : in mem_wb_t;
        flush_id_ex1, flush_ex1_ex2 : in std_logic;
        flag_kill, flag_save, flag_restore : in std_logic;
        flag_clear : in flags_t;
        rf_addr_a, rf_addr_b : out reg_id_t;
        stall : out std_logic;
        ccr : out flags_t;
        id_ex1 : out id_ex1_t;
        ex1_ex2 : out ex1_ex2_t
    );
end entity;

architecture rtl of datapath is
    signal d : ctrl_t;
    signal ra, rb : reg_id_t;
    -- x holds the current EX1 instruction, y holds the previous EX1 result.
    signal x : id_ex1_t;
    signal y : ex1_ex2_t;
    signal blocked : std_logic;
    signal a, b, immediate, alu_b, result : word_t;
    signal current, shadow, computed : flags_t;
begin
    -- Send the two source register numbers to the register file.
    ra <= if_id.ir(23 downto 21);
    rb <= if_id.ir(20 downto 18);
    rf_addr_a <= ra;
    rf_addr_b <= rb;
    id_ex1 <= x;
    ex1_ex2 <= y;
    stall <= blocked;
    ccr <= current;

    decode_op : entity work.decoder port map (if_id.ir(31 downto 27), d);
    -- Forward newer values to EX1 and stall Decode if a load is still pending.
    hazards : entity work.data_hazards
        port map (d, ra, rb, x, y, ex2_mem, mem_wb, blocked, a, b);

    -- FFFF means -1 for IADD and 65535 for LDM.
    immediate <= std_logic_vector(resize(signed(x.imm), 32))
                 when x.ctrl.imm_sign = '1' else x"0000" & x.imm;
    -- Select B from a register, an immediate, constant 1 or the input port.
    with x.ctrl.b_sel select alu_b <=
        immediate when "01", x"00000001" when "10",
        in_port when "11", b when others;
    calculate : entity work.alu port map (x.ctrl.alu_op, a, alu_b, result, computed);

    process(clk)
        variable next_ctrl : ctrl_t;
    begin
        if rising_edge(clk) then
            -- Fetch holds IF/ID on a stall. Older instructions keep moving.
            if rst = '1' or flush_id_ex1 = '1' or blocked = '1' then
                x <= ID_EX1_NOP;
            else
                next_ctrl := d;
                next_ctrl.read_a := '0';
                next_ctrl.read_b := '0';
                x.ctrl <= next_ctrl;
                x.a <= rf_data_a;
                x.b <= rf_data_b;
                x.npc <= if_id.npc;
                x.imm <= if_id.ir(15 downto 0);
                x.rd <= if_id.ir(26 downto 24);
                -- Keep the register numbers so forwarding can match later writes.
                x.ra <= ra;
                x.rb <= rb;
            end if;

            if rst = '1' or flush_ex1_ex2 = '1' then
                y <= EX1_EX2_NOP;
            else
                -- Keep EX2, MEM and WB controls only. A zero control is a bubble.
                next_ctrl := x.ctrl;
                next_ctrl.alu_op := ALU_PASS_A;
                next_ctrl.b_sel := "00";
                next_ctrl.imm_sign := '0';
                next_ctrl.flag_en := "000";
                next_ctrl.set_c := '0';
                next_ctrl.d2_sel := '0';
                y.ctrl <= next_ctrl;
                y.result <= result;
                y.rd <= x.rd;
                -- SWAP writes A to Rd and the old B value to Ra.
                y.rd2 <= x.ra;
                y.imm <= x.imm;
                -- CALL and interrupts save the return address. Stores use the data in B.
                if x.ctrl.d2_sel = '1' then y.d2 <= x.npc;
                else y.d2 <= b;
                end if;
            end if;
        end if;
    end process;

    process(clk)
        variable mask : flags_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                current <= "000";
                shadow <= "000";
            -- RTI restores the flags saved when the interrupt began.
            elsif flag_restore = '1' then
                current <= shadow;
            elsif flag_save = '1' then
                shadow <= current;
            else
                -- Clear an older branch's tested flag before applying a
                -- surviving younger EX1 instruction's flag updates.
                -- Each mask bit selects a new flag (1) or keeps the old flag (0).
                mask := x.ctrl.flag_en;
                if (x.ctrl.alu_op = ALU_SHL or x.ctrl.alu_op = ALU_SHR)
                   and x.imm(4 downto 0) = "00000" then
                    -- A shift by zero leaves carry unchanged.
                    mask(2) := '0';
                end if;
                -- A wrong prediction discards EX1. Only the older branch may clear a flag.
                if flag_kill = '1' or flush_ex1_ex2 = '1' then
                    current <= current and not flag_clear;
                -- On a correct prediction, SETC at the target can set carry again.
                elsif x.ctrl.set_c = '1' then
                    current <= (current and not flag_clear) or "100";
                else
                    -- Apply EX1 last so a new flag value wins over the branch clear.
                    current <= ((current and not flag_clear) and not mask)
                               or (computed and mask);
                end if;
            end if;
        end if;
    end process;
end architecture;
