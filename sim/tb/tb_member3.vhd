library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- Test-only driver for the missing IF and redirect logic.
entity tb_member3 is
    generic (scenario : positive := 1);
end entity;

architecture test of tb_member3 is
    signal clk, rst, flush, returning, save, restore : std_logic := '0';
    signal stall, passed : std_logic := '0';
    signal addr_a, vector_addr : std_logic_vector(11 downto 0) := x"000";
    signal pc, q_a, q_b, sp, out_port : word_t;
    signal flags : flags_t;
    signal fetched : if_id_t := IF_ID_NOP;
    signal x : id_ex1_t;
    signal y : ex1_ex2_t;
    signal m : ex2_mem_t;
    signal w : mem_wb_t;
begin
    dut : entity work.cpu_core port map (
        clk, rst, x"12345678", out_port, addr_a, fetched,
        flush, flush, returning, flush, save, restore, "000",
        q_a, q_b, sp, vector_addr, stall, flags, x, y, m, w);

    returning <= m.ctrl.ret_pc;
    restore <= m.ctrl.restore_ccr;
    save <= y.ctrl.int_entry and not returning;
    flush <= '1' when returning = '1' or save = '1' or y.ctrl.branch = "100" else '0';

    process
        variable incoming : if_id_t;
        variable next_pc : word_t;
        variable load_vector, blocked : boolean := false;
        variable stalls : natural := 0;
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
        next_pc := q_a;
        addr_a <= next_pc(11 downto 0);
        pc <= next_pc;
        tick;
        incoming := IF_ID_NOP;
        if scenario = 4 then
            -- Model an already accepted external interrupt before the first fetch.
            incoming := (OP_INTR & "000" & x"000000", pc);
            tick;
            fetched <= incoming;
            incoming := IF_ID_NOP;
            blocked := true;
        end if;
        for cycle in 1 to 500 loop
            wait for 1 ns;
            exit when w.ctrl.halt = '1';
            next_pc := pc;
            if load_vector then
                next_pc := q_a;
                load_vector := false;
                blocked := false;
                incoming := IF_ID_NOP;
            elsif returning = '1' then
                next_pc := q_b;
                blocked := false;
                incoming := IF_ID_NOP;
            elsif save = '1' then
                next_pc := x"00000" & vector_addr;
                load_vector := true;
                incoming := IF_ID_NOP;
            elsif y.ctrl.branch = "100" then
                next_pc := x"0000" & y.imm;
                blocked := false;
                incoming := IF_ID_NOP;
            elsif stall = '1' then
                stalls := stalls + 1;
            elsif blocked then
                incoming := IF_ID_NOP;
            else
                next_pc := std_logic_vector(unsigned(pc) + 1);
                incoming := (q_a, next_pc);
                blocked := q_a(31 downto 27) = OP_HLT;
            end if;
            addr_a <= next_pc(11 downto 0);
            pc <= next_pc;
            tick;
            fetched <= incoming;
        end loop;
        assert w.ctrl.halt = '1' report "HLT timeout" severity failure;
        tick;
        assert sp = x"00000FFF" report "Unbalanced stack" severity failure;
        case scenario is
            when 1 => assert flags = "110" and out_port = x"12345678" and stalls = 0 severity failure;
            when 2 => assert flags = "000" and out_port = x"00000000" and stalls = 0 severity failure;
            when 3 => assert flags = "100" and out_port = x"0000000D" and stalls = 5 severity failure;
            when 4 => assert flags = "100" and out_port = x"0000ABCD" and stalls = 2 severity failure;
            when others => report "Invalid scenario" severity failure;
        end case;
        passed <= '1';
        wait;
    end process;
end architecture;
