library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory_stage is
    port (
        clk, rst, flush_ex2_mem : in std_logic;
        ex1_ex2 : in ex1_ex2_t;
        addr_a : in std_logic_vector(11 downto 0);
        vector_addr : out std_logic_vector(11 downto 0);
        q_a, q_b, sp : out word_t;
        ex2_mem : out ex2_mem_t
    );
end entity;

architecture rtl of memory_stage is
    signal stack, address_b : unsigned(31 downto 0);
    signal re_b, we_b : std_logic;
begin
    sp <= std_logic_vector(stack);
    vector_addr <= x"001" when ex1_ex2.ctrl.hw_int = '1' else
                   x"003" when ex1_ex2.imm(0) = '1' else x"002";

    with ex1_ex2.ctrl.sp_op select address_b <=
        stack when "01",
        stack + 1 when "10",
        unsigned(ex1_ex2.result) + unsigned(ex1_ex2.imm) when others;

    re_b <= ex1_ex2.ctrl.mem_read and not rst and not flush_ex2_mem;
    we_b <= ex1_ex2.ctrl.mem_write and not rst and not flush_ex2_mem;

    memory : entity work.unified_ram port map (
        clk, addr_a, std_logic_vector(address_b(11 downto 0)),
        ex1_ex2.d2, re_b, we_b, q_a, q_b);

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                stack <= x"00000FFF";
                ex2_mem <= EX2_MEM_NOP;
            elsif flush_ex2_mem = '1' then
                ex2_mem <= EX2_MEM_NOP;
            else
                if ex1_ex2.ctrl.sp_op = "01" then
                    stack <= stack - 1;
                elsif ex1_ex2.ctrl.sp_op = "10" then
                    stack <= stack + 1;
                end if;
                ex2_mem <= (ex1_ex2.ctrl, ex1_ex2.result, ex1_ex2.d2,
                            ex1_ex2.rd, ex1_ex2.rd2);
            end if;
        end if;
    end process;
end architecture;
