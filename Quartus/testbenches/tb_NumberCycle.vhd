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
use ieee.numeric_std.all;

entity tb_NumberCycle is end tb_NumberCycle;
architecture test of tb_NumberCycle is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal load, en, tick, stop : std_logic := '0';
    signal startdigit, digit : std_logic_vector(3 downto 0) := "0000";

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.NumberCycle port map (clk, reset, load, startdigit, en, tick, stop, digit);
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
        cycles; reset <= '0';
        for i in 0 to 9 loop
            startdigit <= std_logic_vector(to_unsigned(i,4)); load <= '1'; cycles; load <= '0';
            check(digit = startdigit, "Load start digit");
            tick <= '1'; cycles(2); check(digit = startdigit, "Disabled counter moved");
        end loop;
        startdigit <= "0000"; load <= '1'; cycles; load <= '0'; en <= '1';
        for i in 1 to 21 loop
            cycles; check(digit = std_logic_vector(to_unsigned(i mod 10,4)), "Decimal wrap or increment error");
        end loop;
        stop <= '1'; cycles; check(digit = "0001", "Stop must beat tick");
        load <= '1'; startdigit <= "1001"; cycles; check(digit = "1001", "Load must beat stop and tick");
        reset <= '1'; cycles; check(digit = "0000", "Reset must beat every control");
        if errors = 0 then
            report "tb_NumberCycle: PASS" severity note;
        else
            report "tb_NumberCycle: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
