library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity tb_controls is end entity;

architecture test of tb_controls is
    signal clk, rst, flush_id, flush_ex, kill, save, restore : std_logic := '0';
    signal clear : flags_t := "000";
    signal flags : flags_t;
    signal f : if_id_t := IF_ID_NOP;
    signal x : id_ex1_t;
    signal y : ex1_ex2_t;
    signal stall : std_logic;
    signal a : word_t := x"00000003";
begin
    dut : entity work.datapath port map (
        clk, rst, f, a, x"00000005", x"00000000", EX2_MEM_NOP, MEM_WB_NOP,
        flush_id, flush_ex, kill, save, restore, clear, open, open, stall, flags, x, y);

    process
        procedure step(op : opcode_t; imm : imm_t := x"0000") is
        begin
            f.ir <= op & "00101001100" & imm;
            f.npc <= x"12345678";
            wait for 5 ns; clk <= '1';
            wait for 5 ns; clk <= '0';
        end procedure;
        procedure execute(op : opcode_t; imm : imm_t := x"0000") is
        begin
            step(op, imm);
            step(OP_NOP);
        end procedure;
    begin
        rst <= '1'; step(OP_SETC); rst <= '0';
        assert x = ID_EX1_NOP and y = EX1_EX2_NOP and flags = "000" severity failure;
        execute(OP_CMP);
        assert y.result = x"FFFFFFFE" and y.ctrl.reg_write = '0' and flags = "110" severity failure;
        save <= '1'; step(OP_NOP); save <= '0';
        execute(OP_IADD, x"FFFF");
        assert flags = "100" and y.result = x"00000002" severity failure;
        execute(OP_SHR, x"0000");
        assert flags = "100" and y.result = a severity failure;
        execute(OP_SHL, x"0020");
        assert flags = "100" and y.result = a severity failure;
        execute(OP_SHL, x"001F");
        assert flags = "110" and y.result = x"80000000" severity failure;
        a <= x"C0000000";
        execute(OP_SHR, x"001F");
        assert flags = "100" and y.result = x"00000001" severity failure;
        execute(OP_SHL, x"0001");
        assert flags = "110" and y.result = x"80000000" severity failure;
        execute(OP_SHR, x"0001");
        assert flags = "000" and y.result = x"60000000" severity failure;
        step(OP_SETC);
        kill <= '1'; step(OP_NOP); kill <= '0';
        assert flags = "000" severity failure;
        step(OP_SETC);
        flush_ex <= '1'; flush_id <= '1'; step(OP_HLT);
        flush_ex <= '0'; flush_id <= '0';
        assert flags = "000" and x = ID_EX1_NOP and y = EX1_EX2_NOP severity failure;
        restore <= '1'; clear <= "100"; step(OP_SETC); restore <= '0';
        assert flags = "110" severity failure;
        -- A surviving SETC sets carry after the older branch clears it.
        step(OP_NOP);
        assert flags = "110" severity failure;
        -- With a NOP in EX1, only the branch clear takes effect.
        step(OP_NOP); clear <= "000";
        assert flags = "010" severity failure;
        execute(OP_JZ); assert y.ctrl.branch = "001" severity failure;
        execute(OP_JN); assert y.ctrl.branch = "010" severity failure;
        execute(OP_JC); assert y.ctrl.branch = "011" severity failure;
        execute(OP_JMP); assert y.ctrl.branch = "100" and y.ctrl.mem_write = '0' severity failure;
        execute(OP_CALL, x"0040");
        assert y.ctrl.branch = "100" and y.ctrl.sp_op = "01" and y.ctrl.mem_write = '1'
            and y.d2 = f.npc and y.imm = x"0040" severity failure;
        execute(OP_INT, x"0001");
        assert y.ctrl.int_entry = '1' and y.ctrl.hw_int = '0' and y.d2 = f.npc severity failure;
        execute(OP_INTR);
        assert y.ctrl.hw_int = '1' and y.ctrl.mem_write = '1' and y.d2 = f.npc severity failure;
        execute(OP_RET);
        assert y.ctrl.ret_pc = '1' and y.ctrl.restore_ccr = '0' severity failure;
        execute(OP_RTI);
        assert y.ctrl.ret_pc = '1' and y.ctrl.restore_ccr = '1'
            and y.ctrl.mem_read = '1' and y.ctrl.sp_op = "10" severity failure;
        execute(OP_MOV);
        assert y.result = a and y.ctrl.reg_write = '1' severity failure;
        execute("11110"); assert y.ctrl = CTRL_NOP severity failure;
        execute("11111"); assert y.ctrl = CTRL_NOP severity failure;
        rst <= '1'; step(OP_NOP); rst <= '0';
        restore <= '1'; step(OP_NOP);
        assert flags = "000" severity failure;
        report "PASS controls";
        wait;
    end process;
end architecture;
