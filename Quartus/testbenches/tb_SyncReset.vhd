-- File: tb_SyncReset.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of SyncReset.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_SyncReset is end tb_SyncReset;
architecture test of tb_SyncReset is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal rawrst : std_logic := '1';
    signal rst : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.SyncReset generic map (ACTIVELOW => true)
        port map (clk => clk, rawrst => rawrst, reset => rst);
    stimulus : process
        variable errors : natural := 0;
        procedure check(ok : boolean; msg : string) is
        begin
            assert ok report msg severity error;
            if not ok then errors := errors + 1; end if;
        end procedure;
        procedure cycles(n : natural := 1) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
                wait for 1 ns;
            end loop;
        end procedure;

    begin
        wait for 1 ns;
        check(rst = '1', "Power-up reset must assert without a press");
        cycles; check(rst = '1', "Release edge 1");
        cycles; check(rst = '0', "Release edge 2");
        wait for 3 ns; rawrst <= '0'; wait for 1 ns;
        check(rst = '1', "Asynchronous assertion before next clock");
        rawrst <= '1'; cycles; check(rst = '1', "First release clock");
        rawrst <= '0'; wait for 2 ns;
        check(rst = '1', "Release bounce must not deassert reset");
        rawrst <= '1'; cycles; check(rst = '1', "Bounce restarts synchronizer");
        cycles; check(rst = '0', "Second stable clock releases reset");
        if errors = 0 then
            report "tb_SyncReset: PASS" severity note;
        else
            report "tb_SyncReset: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
