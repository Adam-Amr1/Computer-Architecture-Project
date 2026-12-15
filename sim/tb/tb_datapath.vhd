library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use std.textio.all;

-- Straight-line program harness. Only ID, EX1 and data hazards are real RTL.
entity tb_datapath is
    generic (
        image_file : string := "test1.mem";
        scenario : natural := 1;
        max_cycles : positive := 500
    );
end entity;

architecture test of tb_datapath is
    type memory_t is array(0 to 4095) of word_t;
    type registers_t is array(0 to 7) of word_t;
    impure function load_image return memory_t is
        file program : text open read_mode is image_file;
        variable row : line;
        variable data : memory_t;
        variable digit : character;
        variable value : integer;
    begin
        for i in data'range loop
            readline(program, row);
            for j in 7 downto 0 loop
                read(row, digit);
                case digit is
                    when '0' to '9' => value := character'pos(digit) - character'pos('0');
                    when 'A' to 'F' => value := character'pos(digit) - character'pos('A') + 10;
                    when others => report "Bad .mem digit" severity failure;
                end case;
                data(i)(4*j+3 downto 4*j) := std_logic_vector(to_unsigned(value, 4));
            end loop;
        end loop;
        return data;
    end function;

    signal clk, rst, stall : std_logic := '0';
    signal pc, sp, out_port : word_t := (others => '0');
    signal in_port : word_t := x"12345678";
    signal regs : registers_t := (others => (others => '0'));
    signal ra, rb : reg_id_t;
    signal a, b : word_t;
    signal flags : flags_t;
    signal fetched : if_id_t := IF_ID_NOP;
    signal x : id_ex1_t;
    signal y : ex1_ex2_t;
    signal m : ex2_mem_t := EX2_MEM_NOP;
    signal w : mem_wb_t := MEM_WB_NOP;

    function index_of(id : std_logic_vector) return natural is
    begin
        if is_x(id) then return 0; end if;
        return to_integer(unsigned(id));
    end function;
begin
    a <= regs(index_of(ra));
    b <= regs(index_of(rb));
    dut : entity work.datapath port map (
        clk, rst, fetched, a, b, in_port, m, w,
        '0', '0', '0', '0', '0', "000", ra, rb, stall, flags, x, y);

    -- Stand-ins for the two neighbouring members. Delay load data until WB.
    process(clk)
        variable ram : memory_t := load_image;
        variable q_b : word_t;
        variable addr : unsigned(31 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pc <= ram(0);
                sp <= x"00000FFF";
                fetched <= IF_ID_NOP;
                m <= EX2_MEM_NOP;
                w <= MEM_WB_NOP;
                out_port <= (others => '0');
            else
                if stall = '0' then
                    if fetched.ir(31 downto 27) = OP_HLT or x.ctrl.halt = '1'
                       or y.ctrl.halt = '1' or m.ctrl.halt = '1' or w.ctrl.halt = '1' then
                        fetched <= IF_ID_NOP;
                    else
                        fetched.ir <= ram(index_of(pc(11 downto 0)));
                        fetched.npc <= std_logic_vector(unsigned(pc)+1);
                        pc <= std_logic_vector(unsigned(pc)+1);
                    end if;
                end if;
                assert y.ctrl.branch = "000" and y.ctrl.ret_pc = '0' and y.ctrl.int_entry = '0'
                    report "Control flow requires integrated CPU" severity failure;
                if w.ctrl.out_en = '1' then out_port <= w.wb_data; end if;
                w <= (m.ctrl, m.result, m.d2, m.rd, m.rd2);
                if m.ctrl.mem_to_reg = '1' then w.wb_data <= q_b; end if;
                m <= (y.ctrl, y.result, y.d2, y.rd, y.rd2);
                addr := unsigned(y.result) + unsigned(y.imm);
                if y.ctrl.sp_op = "01" then
                    addr := unsigned(sp);
                    sp <= std_logic_vector(unsigned(sp)-1);
                elsif y.ctrl.sp_op = "10" then
                    addr := unsigned(sp)+1;
                    sp <= std_logic_vector(addr);
                end if;
                if y.ctrl.mem_read = '1' then q_b := ram(to_integer(addr(11 downto 0))); end if;
                if y.ctrl.mem_write = '1' then ram(to_integer(addr(11 downto 0))) := y.d2; end if;
            end if;
        elsif falling_edge(clk) then
            if rst = '1' then
                regs <= (others => (others => '0'));
            else
                if w.ctrl.reg_write = '1' then regs(index_of(w.rd)) <= w.wb_data; end if;
                if w.ctrl.reg_write2 = '1' then regs(index_of(w.rd2)) <= w.d2; end if;
            end if;
        end if;
    end process;

    process
        variable stalls, consecutive : natural := 0;
        variable expected : registers_t := (others => (others => '0'));
        variable expected_flags : flags_t := "000";
        variable expected_out : word_t := x"00000000";
        variable expected_stalls : natural := 0;
        procedure tick is
        begin
            wait for 5 ns; clk <= '1';
            wait for 5 ns; clk <= '0';
        end procedure;
    begin
        rst <= '1';
        tick;
        wait for 1 ns;
        rst <= '0';
        for i in 1 to max_cycles loop
            if stall = '1' then
                stalls := stalls + 1;
                consecutive := consecutive + 1;
            else
                if scenario = 3 then
                    -- NPC identifies the waiting consumer in directed/datapath.asm.
                    case fetched.npc is
                        when x"0000001C" | x"00000026" =>
                            assert consecutive = 2 report "Immediate dependency" severity failure;
                        when x"0000001F" =>
                            assert consecutive = 1 report "One-gap dependency" severity failure;
                        when others =>
                            assert consecutive = 0 report "False dependency" severity failure;
                    end case;
                end if;
                consecutive := 0;
            end if;
            tick;
            exit when w.ctrl.halt = '1';
        end loop;
        assert w.ctrl.halt = '1' report "Timeout waiting for HLT" severity failure;
        case scenario is
            when 1 =>
                expected(0) := x"00010000";
                expected(1) := x"FFFFFFFF";
                expected(2) := x"12345678";
                expected_flags := "110";
                expected_out := x"12345678";
            when 2 =>
                expected := (x"00000005", x"00000003", x"00000004", x"00000020",
                             x"FFFFFFFE", x"00000000", x"00000001", x"00000015");
            when 3 =>
                expected := (x"0000000D", x"00000004", x"00000004", x"00000003",
                             x"0000FFFF", x"00000003", x"0000000D", x"0000000D");
                expected_out := x"0000000D";
                expected_flags := "100";
                expected_stalls := 5;
            when 0 =>
                report "HLT reached, no expected state supplied";
                wait;
            when others => report "Unknown scenario" severity failure;
        end case;
        for i in regs'range loop
            assert regs(i) = expected(i) report "Wrong R" & integer'image(i) severity failure;
        end loop;
        assert flags = expected_flags report "Wrong flags" severity failure;
        assert sp = x"00000FFF" report "Wrong SP" severity failure;
        assert out_port = expected_out report "Wrong OUT" severity failure;
        assert stalls = expected_stalls report "Unexpected stalls" severity failure;
        report "PASS datapath " & image_file & " stalls=" & integer'image(stalls);
        wait;
    end process;
end architecture;
