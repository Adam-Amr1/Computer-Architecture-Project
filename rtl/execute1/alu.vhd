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
    -- Reversing the wires before and after a left shift gives a right shift.
    function reverse_bits(v : word_t) return word_t is
        variable r : word_t;
    begin
        for i in v'range loop
            r(i) := v(31 - i);
        end loop;
        return r;
    end function;
begin
    -- The result follows the inputs. The datapath stores it on the clock edge.
    process(op, a, b)
        variable rhs : word_t;
        variable sub : std_logic;
        variable sum : unsigned(33 downto 0);
        variable wide : unsigned(32 downto 0);
        variable n : natural range 0 to 31;
        variable r : word_t;
        variable carry : std_logic;
    begin
        carry := '0';
        -- Default to PASS A for operations like MOV.
        r := a;
        case op is
            when ALU_ADD | ALU_SUB =>
                -- Subtract as A + not B + 1. The two low bits supply carry-in.
                sub := '0';
                rhs := b;
                if op = ALU_SUB then
                    sub := '1';
                    rhs := not b;
                end if;
                sum := unsigned('0' & a & sub) + unsigned('0' & rhs & sub);
                r := std_logic_vector(sum(32 downto 1));
                -- Subtraction reports borrow, the inverse of carry-out.
                carry := sum(33) xor sub;
            when ALU_AND => r := a and b;
            when ALU_NOT => r := not a;
            when ALU_SHL | ALU_SHR =>
                -- Both directions use one shifter. Bit 32 catches the last bit out.
                n := to_integer(unsigned(b(4 downto 0)));
                if op = ALU_SHR then r := reverse_bits(a); end if;
                wide := shift_left(unsigned('0' & r), n);
                carry := wide(32);
                r := std_logic_vector(wide(31 downto 0));
                if op = ALU_SHR then r := reverse_bits(r); end if;
            when ALU_PASS_B => r := b;
            when others => null;
        end case;
        result <= r;
        -- The ALU suggests C, N and Z. The datapath chooses which to save.
        flags(2) <= carry;
        flags(1) <= r(31);
        if r = x"00000000" then flags(0) <= '1';
        else flags(0) <= '0';
        end if;
    end process;
end architecture;
