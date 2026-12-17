library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity register_file is
    port (
        clk, rst : in std_logic;
        ra, rb : in reg_id_t;
        wb : in mem_wb_t;
        a, b : out word_t
    );
end entity;

architecture rtl of register_file is
    type registers_t is array (0 to 7) of word_t;
    signal regs : registers_t;
begin
    -- Decode addresses are unknown for the first simulation delta.
    a <= (others => '0') when is_x(ra) else regs(to_integer(unsigned(ra)));
    b <= (others => '0') when is_x(rb) else regs(to_integer(unsigned(rb)));

    process(clk)
    begin
        if falling_edge(clk) then
            if rst = '1' then
                regs <= (others => (others => '0'));
            else
                if wb.ctrl.reg_write = '1' then
                    regs(to_integer(unsigned(wb.rd))) <= wb.wb_data;
                end if;
                if wb.ctrl.reg_write2 = '1' then
                    regs(to_integer(unsigned(wb.rd2))) <= wb.d2;
                end if;
            end if;
        end if;
    end process;
end architecture;
