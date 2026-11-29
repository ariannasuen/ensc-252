-- File: tb_SyncInput.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of SyncInput.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_SyncInput is end tb_SyncInput;
architecture test of tb_SyncInput is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal pressed : std_logic := '0';
    signal rawlow, pulse_low, pulse_high : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    rawlow <= not pressed;
    low_dut : entity work.SyncInput generic map (true, 4)
        port map (clk, reset, rawlow, pulse_low);
    high_dut : entity work.SyncInput generic map (false, 4)
        port map (clk, reset, pressed, pulse_high);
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
        variable t : time;
        variable previous : std_logic := '0';
        procedure sample(n, expected : natural) is
            variable count : natural := 0;
        begin
            for j in 1 to n loop
                cycles;
                check(pulse_low = pulse_high, "ACTIVELOW polarity mismatch");
                check(pulse_low = '0' or pulse_low = '1', "Unknown pulse");
                check(not (previous = '1' and pulse_low = '1'), "Pulse wider than one clock");
                if pulse_low = '1' then count := count + 1; end if;
                previous := pulse_low;
            end loop;
            check(count = expected, "Unexpected pulse count");
        end procedure;

    begin
        cycles(2); reset <= '0'; sample(8, 0);
        pressed <= '1'; t := now;
        sample(2, 0); sample(1, 1);
        report "Raw press to pulse observed: " & time'image(now-t) severity note;
        sample(1, 0); sample(12, 0); -- long hold
        pressed <= '0'; sample(1, 0); pressed <= '1'; sample(8, 0);
        pressed <= '0'; sample(8, 0); pressed <= '1'; sample(8, 1);
        -- Bounce on press: one clock high, one low, then held high.
        pressed <= '0'; sample(8, 0); pressed <= '1'; sample(1, 0);
        pressed <= '0'; sample(1, 0); pressed <= '1'; sample(10, 1);
        -- Edge exactly on a clock: digital simulation only.
        pressed <= '0'; sample(8, 0);
        wait until rising_edge(clk); pressed <= '1'; sample(8, 1);
        reset <= '1'; sample(2, 0); reset <= '0'; sample(12, 0);
        pressed <= '0'; sample(8, 0); pressed <= '1'; sample(8, 1);
        if errors = 0 then
            report "tb_SyncInput: PASS" severity note;
        else
            report "tb_SyncInput: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
