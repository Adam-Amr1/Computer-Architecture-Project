library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- Shared datapath for the processor and isolated stage tests.
entity cpu_core is
    port (
        clk, rst : in std_logic;
        in_port : in word_t;
        out_port : out word_t;
        addr_a : in std_logic_vector(11 downto 0);
        if_id : in if_id_t;
        flush_id_ex1, flush_ex1_ex2, flush_ex2_mem : in std_logic;
        flag_kill, flag_save, flag_restore : in std_logic;
        flag_clear : in flags_t;
        q_a, q_b, sp : out word_t;
        vector_addr : out std_logic_vector(11 downto 0);
        stall : out std_logic;
        ccr : out flags_t;
        id_ex1 : out id_ex1_t;
        ex1_ex2 : out ex1_ex2_t;
        ex2_mem : out ex2_mem_t;
        mem_wb : out mem_wb_t
    );
end entity;

architecture rtl of cpu_core is
    signal ra, rb : reg_id_t;
    signal a, b, data_b : word_t;
    signal y : ex1_ex2_t;
    signal m : ex2_mem_t;
    signal w : mem_wb_t;
begin
    rf : entity work.register_file port map (clk, rst, ra, rb, w, a, b);
    execute : entity work.datapath port map (
        clk, rst, if_id, a, b, in_port, m, w,
        flush_id_ex1, flush_ex1_ex2, flag_kill, flag_save, flag_restore,
        flag_clear, ra, rb, stall, ccr, id_ex1, y);
    mem : entity work.memory_stage port map (
        clk, rst, flush_ex2_mem, y, addr_a, vector_addr, q_a, data_b, sp, m);
    commit : entity work.writeback port map (clk, rst, m, data_b, w, out_port);

    q_b <= data_b;
    ex1_ex2 <= y;
    ex2_mem <= m;
    mem_wb <= w;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity cpu is
    -- Static is the ranking mode. Enable prediction for the bonus run.
    generic (DYNAMIC_PREDICTION : boolean := false);
    port (
        clk, rst, intr : in std_logic;
        in_port : in word_t;
        out_port : out word_t
    );
end entity;

architecture rtl of cpu is
    signal pc, next_pc, q_a, q_b, sp : word_t;
    signal vector_addr : std_logic_vector(11 downto 0);
    signal fetched, incoming : if_id_t;
    signal x : id_ex1_t;
    signal y : ex1_ex2_t;
    signal m : ex2_mem_t;
    signal w : mem_wb_t;
    signal ccr, clear_mask : flags_t;
    signal stall, taken, redirect, returning, entry, restore : std_logic;
    signal load_vector, halted, fetch_block, halt_busy : std_logic;
    signal pending, active, in_flight, drain, inject, admit : std_logic;
    signal count : natural range 0 to 5;
    signal decoded_fetch : if_id_t;
    signal op : opcode_t;
    -- Direct-mapped two-bit counters, indexed by instruction word address.
    type counter_table is array (0 to 63) of unsigned(1 downto 0);
    signal counters : counter_table := (others => "01");
    signal predicted, pred_id, pred_x, pred_y : std_logic;
    signal fall_id, fall_x, fall_y : word_t;
    signal branch_miss : std_logic;
    function conditional_op(o : opcode_t) return boolean is
    begin
        return o = OP_JZ or o = OP_JN or o = OP_JC;
    end function;
begin
    core : entity work.cpu_core port map (
        clk => clk, rst => rst, in_port => in_port, out_port => out_port,
        addr_a => next_pc(11 downto 0), if_id => decoded_fetch,
        flush_id_ex1 => redirect, flush_ex1_ex2 => redirect,
        flush_ex2_mem => returning, flag_kill => redirect,
        flag_save => entry, flag_restore => restore, flag_clear => clear_mask,
        q_a => q_a, q_b => q_b, sp => sp, vector_addr => vector_addr,
        stall => stall, ccr => ccr, id_ex1 => x, ex1_ex2 => y,
        ex2_mem => m, mem_wb => w);

    -- EX2 resolves direct branches using the flags from the older instruction.
    with y.ctrl.branch select taken <=
        ccr(0) when "001", ccr(1) when "010", ccr(2) when "011",
        '1' when "100", '0' when others;

    returning <= m.ctrl.ret_pc;
    restore <= m.ctrl.restore_ccr;
    entry <= y.ctrl.int_entry and not returning;
    -- A conditional branch needs a flush only when the guess was wrong.
    branch_miss <= (taken xor pred_y) when
        y.ctrl.branch = "001" or y.ctrl.branch = "010" or y.ctrl.branch = "011"
        else taken;
    redirect <= returning or branch_miss or entry;
    -- The high bit predicts taken for 10 and 11. Static mode predicts fall-through.
    predicted <= counters(to_integer(unsigned(pc(5 downto 0))))(1)
        when DYNAMIC_PREDICTION and conditional_op(q_a(31 downto 27))
        and not is_x(pc(5 downto 0)) else '0';

    -- Tags follow the same holds and flushes as IF/ID, ID/EX1 and EX1/EX2.
    process(clk)
        variable idx : integer range 0 to 63;
        variable branch_pc : unsigned(31 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                counters <= (others => "01");
                pred_id <= '0'; pred_x <= '0'; pred_y <= '0';
                fall_id <= (others => '0'); fall_x <= (others => '0');
                fall_y <= (others => '0');
            else
                if DYNAMIC_PREDICTION and returning = '0' and
                   (y.ctrl.branch = "001" or y.ctrl.branch = "010" or y.ctrl.branch = "011") then
                    -- The saved fall-through address is the branch address plus one.
                    branch_pc := unsigned(fall_y) - 1;
                    idx := to_integer(branch_pc(5 downto 0));
                    -- Stop at 11 or 00 so a strong prediction cannot wrap around.
                    if taken = '1' and counters(idx) /= "11" then
                        counters(idx) <= counters(idx) + 1;
                    elsif taken = '0' and counters(idx) /= "00" then
                        counters(idx) <= counters(idx) - 1;
                    end if;
                end if;
                if redirect = '1' or load_vector = '1' then
                    pred_id <= '0'; fall_id <= (others => '0');
                elsif stall = '0' then
                    pred_id <= predicted and admit;
                    fall_id <= std_logic_vector(unsigned(pc) + 1);
                end if;
                if redirect = '1' or stall = '1' then
                    pred_x <= '0'; fall_x <= (others => '0');
                else
                    pred_x <= pred_id; fall_x <= fall_id;
                end if;
                if redirect = '1' then
                    pred_y <= '0'; fall_y <= (others => '0');
                else
                    pred_y <= pred_x; fall_y <= fall_x;
                end if;
            end if;
        end if;
    end process;
    clear_mask <= "001" when returning = '0' and taken = '1' and y.ctrl.branch = "001" else
                  "010" when returning = '0' and taken = '1' and y.ctrl.branch = "010" else
                  "100" when returning = '0' and taken = '1' and y.ctrl.branch = "011" else
                  "000";

    -- In static mode PC already holds the return address of a valid
    -- decoded instruction. Stalls hold PC and interrupt injection saves PC.
    decoded_fetch.ir <= fetched.ir;
    decoded_fetch.npc <= fetched.npc when DYNAMIC_PREDICTION else pc;
    op <= fetched.ir(31 downto 27);
    halt_busy <= '1' when op = OP_HLT or x.ctrl.halt = '1' or y.ctrl.halt = '1'
                 or halted = '1' else '0';
    fetch_block <= '1' when halt_busy = '1' or op = OP_RET or op = OP_RTI
                   or x.ctrl.ret_pc = '1' or y.ctrl.ret_pc = '1' else '0';

    -- A pending request never blocks the software interrupt handler itself.
    drain <= pending and not active and not in_flight;
    inject <= '1' when drain = '1' and count = 5 and fetch_block = '0'
              and stall = '0' and redirect = '0' and load_vector = '0' and rst = '0' else '0';

    -- RAM A samples next_pc on the same edge that registers pc and IF/ID.
    process(rst, load_vector, returning, entry, taken, stall, fetch_block,
            inject, drain, in_flight, pc, q_a, q_b, vector_addr, y, fetched, predicted, pred_y, fall_y, branch_miss)
        variable sequential : word_t;
    begin
        sequential := std_logic_vector(unsigned(pc) + 1);
        next_pc <= pc;
        incoming <= IF_ID_NOP;
        admit <= '0';
        if rst = '1' then
            next_pc <= (others => '0');
        elsif load_vector = '1' then
            next_pc <= q_a;
        elsif returning = '1' then
            next_pc <= q_b;
        elsif entry = '1' then
            next_pc <= x"00000" & vector_addr;
        elsif branch_miss = '1' then
            if taken = '1' then
                next_pc <= x"0000" & y.imm;
            else
                -- We guessed taken. Resume at the instruction after the branch.
                next_pc <= fall_y;
            end if;
        elsif stall = '1' then
            null;
        elsif fetch_block = '1' then
            null;
        elsif inject = '1' then
            incoming <= (OP_INTR & "000" & x"000000", pc);
        elsif drain = '0' and in_flight = '0' then
            incoming <= (q_a, sequential);
            -- Use the target in the fetched instruction without waiting for EX2.
            if predicted = '1' then
                next_pc <= x"0000" & q_a(15 downto 0);
            else
                next_pc <= sequential;
            end if;
            admit <= '1';
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or load_vector = '1' or redirect = '1' or admit = '1' then
                pc <= next_pc;
            end if;
            if stall = '0' or redirect = '1' or rst = '1' or load_vector = '1' then
                fetched <= incoming;
            end if;
            if rst = '1' then
                load_vector <= '1';
                halted <= '0';
                active <= '0';
                pending <= '0';
                in_flight <= '0';
                count <= 0;
            else
                load_vector <= entry;
                if y.ctrl.halt = '1' and returning = '0' then
                    halted <= '1';
                    pending <= '0';
                elsif intr = '1' and active = '0' and halted = '0' then
                    pending <= '1';
                end if;

                if restore = '1' then
                    active <= '0';
                elsif entry = '1' then
                    active <= '1';
                    if y.ctrl.hw_int = '1' then
                        pending <= '0';
                        in_flight <= '0';
                    end if;
                end if;

                if inject = '1' then
                    in_flight <= '1';
                    count <= 0;
                elsif drain = '1' and stall = '0' and redirect = '0'
                      and load_vector = '0' and fetch_block = '0' then
                    count <= count + 1;
                else
                    count <= 0;
                end if;
            end if;
        end if;
    end process;

    -- synthesis translate_off
    -- Count only instructions surviving to EX2. Remember the fetch edge of HLT.
    metrics : block
        signal cycles, instructions, halt_cycle, stalls, interrupts : natural := 0;
    begin
        process(clk)
            variable valid_id, valid_x, valid_y : boolean;
            variable request_edge, fetch_id, fetch_x, fetch_y : natural;
        begin
            if rising_edge(clk) then
                if rst = '1' then
                    cycles <= 0;
                    instructions <= 0;
                    halt_cycle <= 0;
                    stalls <= 0;
                    interrupts <= 0;
                    request_edge := 0;
                    valid_id := false;
                    valid_x := false;
                    valid_y := false;
                elsif halted = '0' then
                    cycles <= cycles + 1;
                    if entry = '1' and y.ctrl.hw_int = '1' then
                        interrupts <= interrupts + 1;
                    end if;
                    if valid_y and returning = '0' then
                        instructions <= instructions + 1;
                        if y.ctrl.halt = '1' then
                            halt_cycle <= fetch_y;
                        end if;
                    end if;
                    if redirect = '1' then
                        valid_id := false;
                        valid_x := false;
                        valid_y := false;
                    else
                        valid_y := valid_x;
                        fetch_y := fetch_x;
                        if stall = '1' then
                            stalls <= stalls + 1;
                            valid_x := false;
                        else
                            valid_x := valid_id;
                            fetch_x := fetch_id;
                            valid_id := admit = '1';
                            fetch_id := request_edge;
                        end if;
                    end if;
                    -- Port A samples next_pc now. Tag its response for the
                    -- next admission, retaining the first request on a hold.
                    -- Vector slots are pointers, not instruction requests.
                    if load_vector = '1' or returning = '1' or taken = '1'
                       or admit = '1' then
                        request_edge := cycles + 1;
                    end if;
                end if;
            end if;
        end process;
    end block;
    -- synthesis translate_on
end architecture;
