library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity writeback is
    port (
        clk, rst : in std_logic;
        ex2_mem : in ex2_mem_t;
        q_b : in word_t;
        mem_wb : out mem_wb_t;
        out_port : out word_t
    );
end entity;

architecture rtl of writeback is
    signal wb : mem_wb_t;
begin
    mem_wb <= wb;
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                wb <= MEM_WB_NOP;
                out_port <= (others => '0');
            else
                wb <= (ex2_mem.ctrl, ex2_mem.result, ex2_mem.d2,
                       ex2_mem.rd, ex2_mem.rd2);
                if ex2_mem.ctrl.mem_to_reg = '1' then
                    wb.wb_data <= q_b;
                end if;
                if wb.ctrl.out_en = '1' then
                    out_port <= wb.wb_data;
                end if;
            end if;
        end if;
    end process;
end architecture;
