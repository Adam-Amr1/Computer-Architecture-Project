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
    type map_t is array (0 to 7) of integer range 0 to 7;
    signal slot : map_t;
    signal words : registers_t;

    function idx(id : reg_id_t) return natural is
    begin
        if is_x(id) then return 0; end if;
        return to_integer(unsigned(id));
    end function;
begin
    a <= words(slot(idx(ra)));
    b <= words(slot(idx(rb)));

    -- Architectural names for ModelSim's R0..R7 probes.
    -- synthesis translate_off
    visible : for i in regs'range generate
        regs(i) <= words(slot(i));
    end generate;
    -- synthesis translate_on

    process(clk)
    begin
        if falling_edge(clk) then
            if rst = '1' then
                words <= (others => (others => '0'));
                slot <= (0, 1, 2, 3, 4, 5, 6, 7);
            elsif wb.ctrl.reg_write2 = '1' then
                -- SWAP exchanges two register names at commit.
                slot(idx(wb.rd)) <= slot(idx(wb.rd2));
                slot(idx(wb.rd2)) <= slot(idx(wb.rd));
            elsif wb.ctrl.reg_write = '1' then
                words(slot(idx(wb.rd))) <= wb.wb_data;
            end if;
        end if;
    end process;
end architecture;
