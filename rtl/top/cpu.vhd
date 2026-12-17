library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- The simulation driver can supply the missing fetch/control signals here.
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
    port (
        clk, rst, intr : in std_logic;
        in_port : in word_t;
        out_port : out word_t
    );
end entity;

architecture rtl of cpu is
begin
    -- Member 1 will replace these idle connections and consume intr.
    core : entity work.cpu_core port map (
        clk => clk, rst => rst, in_port => in_port, out_port => out_port,
        addr_a => x"000", if_id => IF_ID_NOP,
        flush_id_ex1 => '0', flush_ex1_ex2 => '0', flush_ex2_mem => '0',
        flag_kill => '0', flag_save => '0', flag_restore => '0', flag_clear => "000",
        q_a => open, q_b => open, sp => open, vector_addr => open,
        stall => open, ccr => open, id_ex1 => open, ex1_ex2 => open,
        ex2_mem => open, mem_wb => open);
end architecture;
