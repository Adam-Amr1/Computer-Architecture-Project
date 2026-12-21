library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

entity tb_hazards is end entity;

architecture test of tb_hazards is
    signal d : ctrl_t := CTRL_NOP;
    signal x : id_ex1_t := ID_EX1_NOP;
    signal y : ex1_ex2_t := EX1_EX2_NOP;
    signal m : ex2_mem_t := EX2_MEM_NOP;
    signal w : mem_wb_t := MEM_WB_NOP;
    signal stall : std_logic;
    signal a, b : word_t;
begin
    dut : entity work.data_hazards port map (d, "000", "111", x, y, m, w, stall, a, b);
    process
        variable swap_ctrl : ctrl_t := CTRL_NOP;
        procedure check(expected_a, expected_b : word_t; blocked : std_logic) is
        begin
            wait for 1 ns;
            assert a = expected_a report "Operand A priority" severity failure;
            assert b = expected_b report "Operand B priority" severity failure;
            assert stall = blocked report "Load-use request" severity failure;
        end procedure;
    begin
        -- Three writers to R0 and R7. Each pair has unique data.
        x.a <= x"AAAAAAAA";
        x.b <= x"BBBBBBBB";
        x.ra <= "000";
        x.rb <= "111";
        swap_ctrl.reg_write := '1';
        swap_ctrl.reg_write2 := '1';
        y <= (swap_ctrl, x"00000011", x"00000012", x"0000", "000", "111");
        m <= (swap_ctrl, x"00000021", x"00000022", "000", "111");
        w <= (swap_ctrl, x"00000031", x"00000032", "000", "111");
        check(x"00000011", x"00000012", '0');
        y.ctrl.reg_write <= '0';
        check(x"00000021", x"00000012", '0');
        y.ctrl <= CTRL_NOP;
        check(x"00000021", x"00000022", '0');
        x.ra <= "111";
        x.rb <= "000";
        check(x"00000022", x"00000021", '0');
        m.ctrl <= CTRL_NOP;
        check(x"00000032", x"00000031", '0');
        w.ctrl <= CTRL_NOP;
        check(x"AAAAAAAA", x"BBBBBBBB", '0');

        -- A load base must never be selected as data. Decode ignores unused fields.
        y.ctrl.reg_write <= '1';
        y.ctrl.mem_to_reg <= '1';
        check(x"AAAAAAAA", x"BBBBBBBB", '0');
        d.read_a <= '1';
        check(x"AAAAAAAA", x"BBBBBBBB", '1');
        y.ctrl <= CTRL_NOP;
        m.ctrl.reg_write <= '1';
        m.ctrl.mem_to_reg <= '1';
        check(x"AAAAAAAA", x"BBBBBBBB", '0');
        x.rd <= "111";
        x.ctrl.mem_to_reg <= '1';
        x.ctrl.reg_write <= '1';
        check(x"AAAAAAAA", x"BBBBBBBB", '0');
        d.read_b <= '1';
        check(x"AAAAAAAA", x"BBBBBBBB", '1');
        x.ctrl.reg_write <= '0';
        w.ctrl.mem_to_reg <= '1';
        w.ctrl.reg_write <= '1';
        check(x"AAAAAAAA", x"00000031", '0');
        report "PASS hazards";
        wait;
    end process;
end architecture;
