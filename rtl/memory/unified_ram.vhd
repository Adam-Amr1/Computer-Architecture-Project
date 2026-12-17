library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity unified_ram is
    port (
        clk : in std_logic;
        addr_a, addr_b : in std_logic_vector(11 downto 0);
        data_b : in word_t;
        re_b, we_b : in std_logic;
        q_a, q_b : out word_t
    );
end entity;

architecture rtl of unified_ram is
    type memory_t is array (0 to 4095) of word_t;
    signal ram : memory_t;
    attribute ram_init_file : string;
    attribute ram_init_file of ram : signal is "program.mif";
    attribute ramstyle : string;
    attribute ramstyle of ram : signal is "M10K";
begin
    process(clk)
    begin
        if rising_edge(clk) then
            -- Signal writes take effect after both reads, so A sees old data.
            q_a <= ram(to_integer(unsigned(addr_a)));
            if we_b = '1' then
                ram(to_integer(unsigned(addr_b))) <= data_b;
            elsif re_b = '1' then
                q_b <= ram(to_integer(unsigned(addr_b)));
            end if;
        end if;
    end process;
end architecture;
