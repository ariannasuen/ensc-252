-- File: tb_NumberCycle.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of NumberCycle.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_NumberCycle is end tb_NumberCycle;
architecture test of tb_NumberCycle is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal load, en, tick, stop : std_logic := '0';
    signal startdigit, digit : std_logic_vector(3 downto 0) := "0000";

    type binary4_table is array (0 to 15) of std_logic_vector(3 downto 0);
    constant binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.NumberCycle port map (clk, reset, load, startdigit, en, tick, stop, digit);
    stimulus : process
        variable errors : natural := 0;
        variable passed : boolean;
    begin
        wait until clk = '1'; wait for 1 ns;
        reset <= '0';
        for i in 0 to 9 loop
            startdigit <= binary4(i);
            load <= '1';
            wait until clk = '1'; wait for 1 ns;
            load <= '0';
            passed := digit = startdigit;
            assert passed report "Load start digit" severity error;
            if not passed then errors := errors + 1; end if;
            tick <= '1';
            for clock_cycle in 1 to 2 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            passed := digit = startdigit;
            assert passed report "Disabled counter moved" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        startdigit <= "0000";
        load <= '1';
        wait until clk = '1'; wait for 1 ns;
        load <= '0';
        en <= '1';
        for i in 1 to 21 loop
            wait until clk = '1'; wait for 1 ns;
            passed := digit = binary4(i mod 10);
            assert passed report "Decimal wrap or increment error" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        stop <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := digit = "0001";
        assert passed report "Stop must beat tick" severity error;
        if not passed then errors := errors + 1; end if;
        load <= '1';
        startdigit <= "1001";
        wait until clk = '1'; wait for 1 ns;
        passed := digit = "1001";
        assert passed report "Load must beat stop and tick" severity error;
        if not passed then errors := errors + 1; end if;
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := digit = "0000";
        assert passed report "Reset must beat every control" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_NumberCycle: PASS" severity note;
        else
            report "tb_NumberCycle: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
