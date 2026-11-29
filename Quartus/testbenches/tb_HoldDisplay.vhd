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
        variable passed : boolean;
    begin
        wait until clk = '1'; wait for 1 ns;
        reset <= '0';
        en <= '1';
        -- Interval
        for i in 1 to 4 loop
            wait until clk = '1'; wait for 1 ns;
            passed := done = '0';
            assert passed report "Early or wide hold pulse" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        wait until clk = '1'; wait for 1 ns;
        passed := done = '1';
        assert passed report "Missing completion at cycle 5" severity error;
        if not passed then errors := errors + 1; end if;
        -- Interval
        for i in 1 to 4 loop
            wait until clk = '1'; wait for 1 ns;
            passed := done = '0';
            assert passed report "Early or wide hold pulse" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        wait until clk = '1'; wait for 1 ns;
        passed := done = '1';
        assert passed report "Missing completion at cycle 5" severity error;
        if not passed then errors := errors + 1; end if;
        -- keep enable high, two full intervals
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        en <= '0';
        wait until clk = '1'; wait for 1 ns;
        passed := done = '0';
        assert passed report "Disabled" severity error;
        if not passed then errors := errors + 1; end if;
        en <= '1';
        -- Interval
        for i in 1 to 4 loop
            wait until clk = '1'; wait for 1 ns;
            passed := done = '0';
            assert passed report "Early or wide hold pulse" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        wait until clk = '1'; wait for 1 ns;
        passed := done = '1';
        assert passed report "Missing completion at cycle 5" severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        clear <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := done = '0';
        assert passed report "Clear mid-count" severity error;
        if not passed then errors := errors + 1; end if;
        clear <= '0';
        -- Interval
        for i in 1 to 4 loop
            wait until clk = '1'; wait for 1 ns;
            passed := done = '0';
            assert passed report "Early or wide hold pulse" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        wait until clk = '1'; wait for 1 ns;
        passed := done = '1';
        assert passed report "Missing completion at cycle 5" severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := done = '0';
        assert passed report "Reset mid-count" severity error;
        if not passed then errors := errors + 1; end if;
        reset <= '0';
        -- Interval
        for i in 1 to 4 loop
            wait until clk = '1'; wait for 1 ns;
            passed := done = '0';
            assert passed report "Early or wide hold pulse" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        wait until clk = '1'; wait for 1 ns;
        passed := done = '1';
        assert passed report "Missing completion at cycle 5" severity error;
        if not passed then errors := errors + 1; end if;
        en <= '0';
        wait until clk = '1'; wait for 1 ns;
        passed := done = '0';
        assert passed report "Pulse must end" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_HoldDisplay: PASS" severity note;
        else
            report "tb_HoldDisplay: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
