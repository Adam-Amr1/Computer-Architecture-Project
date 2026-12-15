library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
    port (
        op : in alu_op_t;
        a, b : in word_t;
        result : out word_t;
        flags : out flags_t
    );
end entity;

architecture rtl of alu is
begin
    process(op, a, b)
        variable wide : unsigned(32 downto 0);
        variable n : natural range 0 to 31;
        variable r : word_t;
        variable carry : std_logic;
    begin
        carry := '0';
        r := a;
        case op is
            when ALU_ADD | ALU_SUB =>
                if op = ALU_ADD then
                    wide := resize(unsigned(a), 33) + unsigned(b);
                else
                    -- Zero-extended subtraction gives bit 32 = unsigned borrow.
                    wide := resize(unsigned(a), 33) - unsigned(b);
                end if;
                carry := wide(32);
                r := std_logic_vector(wide(31 downto 0));
            when ALU_AND => r := a and b;
            when ALU_NOT => r := not a;
            when ALU_SHL =>
                n := to_integer(unsigned(b(4 downto 0)));
                wide := shift_left(unsigned('0' & a), n);
                r := std_logic_vector(wide(31 downto 0));
                carry := wide(32);
            when ALU_SHR =>
                n := to_integer(unsigned(b(4 downto 0)));
                wide := shift_right(unsigned(a & '0'), n);
                r := std_logic_vector(wide(32 downto 1));
                carry := wide(0);
            when ALU_PASS_B => r := b;
            when others => null;
        end case;
        result <= r;
        flags(2) <= carry;
        flags(1) <= r(31);
        if r = x"00000000" then flags(0) <= '1';
        else flags(0) <= '0';
        end if;
    end process;
end architecture;
