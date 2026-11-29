-- File: tb_HoldDisplay.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of HoldDisplay.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_HoldDisplay is end tb_HoldDisplay;
architecture test of tb_HoldDisplay is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal clear, en, done : std_logic := '0';

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.HoldDisplay generic map (HOLDCYCLES => 5)
        port map (clk, reset, clear, en, done);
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
        procedure interval is
        begin
            for i in 1 to 4 loop cycles; check(done = '0', "Early or wide hold pulse"); end loop;
            cycles; check(done = '1', "Missing completion at cycle 5");
        end procedure;

    begin
        cycles; reset <= '0'; en <= '1';
        interval; interval; -- keep enable high, two full intervals
        cycles(2); en <= '0'; cycles; check(done = '0', "Disabled");
        en <= '1'; interval;
        cycles(2); clear <= '1'; cycles; check(done = '0', "Clear mid-count");
        clear <= '0'; interval;
        cycles(2); reset <= '1'; cycles; check(done = '0', "Reset mid-count");
        reset <= '0'; interval;
        en <= '0'; cycles; check(done = '0', "Pulse must end");
        if errors = 0 then
            report "tb_HoldDisplay: PASS" severity note;
        else
            report "tb_HoldDisplay: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
