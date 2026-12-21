library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity tb_memory_edges is
end entity;

architecture test of tb_memory_edges is
    signal clk, rst, flush, passed : std_logic := '0';
    signal y : ex1_ex2_t := EX1_EX2_NOP;
    signal m : ex2_mem_t;
    signal wb : mem_wb_t := MEM_WB_NOP;
    signal a, b, q_a, q_b, sp : word_t;
begin
    mem : entity work.memory_stage port map (
        clk, rst, flush, y, x"FFF", open, q_a, q_b, sp, m);
    rf : entity work.register_file port map (clk, rst, "000", "111", wb, a, b);

    process
        procedure tick is
        begin
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
            clk <= '0';
            wait for 1 ns;
        end procedure;
    begin
        rst <= '1';
        tick;
        rst <= '0';
        y.result <= x"FFFFF000";
        y.imm <= x"FFFF";
        y.ctrl.mem_write <= '1';
        y.d2 <= x"DEADBEEF";
        tick;

        -- Simultaneous A read and B overwrite at FFF.
        y.d2 <= x"12345678";
        tick;
        assert q_a = x"DEADBEEF" report "Port A did not see old data" severity failure;

        -- An older return kills a younger push, including both side effects.
        flush <= '1';
        y.ctrl.sp_op <= "01";
        y.d2 <= x"BAD0BAD0";
        tick;
        assert q_a = x"12345678" and sp = x"00000FFF" and m = EX2_MEM_NOP
            report "Flush failed" severity failure;
        flush <= '0';
        rst <= '1';
        tick;
        assert q_a = x"12345678" report "Flushed push wrote RAM" severity failure;
        rst <= '0';
        y <= EX1_EX2_NOP;
        y.ctrl.mem_read <= '1';
        y.result <= x"00000FFF";
        tick;
        assert q_b = x"12345678" report "Reset changed RAM" severity failure;

        -- Pop beyond the initial SP to expose accidental 12-bit truncation.
        y.ctrl.sp_op <= "10";
        tick;
        assert sp = x"00001000" report "SP truncated" severity failure;

        wb.ctrl.reg_write <= '1';
        -- Seed R7 and R0 through ordinary writes, then swap their names.
        wb.rd <= "111";
        wb.wb_data <= x"FFFFFFFF";
        tick;
        wb.rd <= "000";
        wb.wb_data <= x"11111111";
        tick;
        wb.ctrl.reg_write2 <= '1';
        wb.rd2 <= "111";
        wb.wb_data <= x"FFFFFFFF";
        wb.d2 <= x"11111111";
        wait for 5 ns;
        clk <= '1';
        wait for 5 ns;
        assert a = x"11111111" and b = x"FFFFFFFF" report "Early RF write" severity failure;
        clk <= '0';
        wait for 1 ns;
        assert a = x"FFFFFFFF" and b = x"11111111" report "SWAP failed" severity failure;
        -- A second SWAP on the next falling edge must undo the first.
        wb.wb_data <= x"11111111";
        wb.d2 <= x"FFFFFFFF";
        tick;
        assert a = x"11111111" and b = x"FFFFFFFF" report "Repeated SWAP failed" severity failure;
        wb.wb_data <= x"FFFFFFFF";
        wb.d2 <= x"11111111";
        tick;
        wb.rd2 <= "000";
        wb.d2 <= x"FFFFFFFF";
        tick;
        assert a = x"FFFFFFFF" and b = x"11111111" report "Self swap failed" severity failure;
        wb.ctrl.reg_write2 <= '0';
        wb.wb_data <= x"DEADBEEF";
        tick;
        assert a = x"DEADBEEF" and b = x"11111111" report "Write after swap failed" severity failure;
        rst <= '1';
        tick;
        assert a = x"00000000" and b = x"00000000" and sp = x"00000FFF"
            report "Reset failed" severity failure;
        passed <= '1';
        wait;
    end process;
end architecture;
