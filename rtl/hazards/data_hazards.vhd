library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity data_hazards is
    port (
        decoded : in ctrl_t;
        ra, rb : in reg_id_t;
        id_ex1 : in id_ex1_t;
        ex1_ex2 : in ex1_ex2_t;
        ex2_mem : in ex2_mem_t;
        mem_wb : in mem_wb_t;
        stall : out std_logic;
        fwd_a, fwd_b : out word_t
    );
end entity;

architecture rtl of data_hazards is
    function waiting(c : ctrl_t; rd : reg_id_t; use_src : ctrl_t;
                     src_a, src_b : reg_id_t) return boolean is
    begin
        return c.mem_to_reg = '1' and c.reg_write = '1' and
            ((use_src.read_a = '1' and rd = src_a) or
             (use_src.read_b = '1' and rd = src_b));
    end function;

    -- R0 is writable. Only WB has actual load data, earlier results are bases.
    function bypass(src : reg_id_t; original : word_t; x : ex1_ex2_t;
                    m : ex2_mem_t; w : mem_wb_t) return word_t is
    begin
        if x.ctrl.reg_write = '1' and x.ctrl.mem_to_reg = '0' and src = x.rd then
            return x.result;
        elsif x.ctrl.reg_write2 = '1' and src = x.rd2 then
            return x.d2;
        elsif m.ctrl.reg_write = '1' and m.ctrl.mem_to_reg = '0' and src = m.rd then
            return m.result;
        elsif m.ctrl.reg_write2 = '1' and src = m.rd2 then
            return m.d2;
        elsif w.ctrl.reg_write = '1' and src = w.rd then
            return w.wb_data;
        elsif w.ctrl.reg_write2 = '1' and src = w.rd2 then
            return w.d2;
        end if;
        return original;
    end function;
begin
    stall <= '1' when waiting(id_ex1.ctrl, id_ex1.rd, decoded, ra, rb) or
                      waiting(ex1_ex2.ctrl, ex1_ex2.rd, decoded, ra, rb) else '0';
    fwd_a <= bypass(id_ex1.ra, id_ex1.a, ex1_ex2, ex2_mem, mem_wb);
    fwd_b <= bypass(id_ex1.rb, id_ex1.b, ex1_ex2, ex2_mem, mem_wb);
end architecture;
