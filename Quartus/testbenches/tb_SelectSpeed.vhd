-- File: tb_SelectSpeed.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of SelectSpeed.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_SelectSpeed is end tb_SelectSpeed;
architecture test of tb_SelectSpeed is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal sw : std_logic_vector(2 downto 0) := "000";
    signal latch_en : std_logic := '0';
    signal valid, invalid : std_logic;
    signal live, saved : std_logic_vector(2 downto 0);

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.SelectSpeed generic map (STABLECYCLES => 4)
        port map (clk, reset, sw, latch_en, valid, invalid, live, saved);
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
        cycles(2); reset <= '0';
        for i in 0 to 7 loop
            sw <= std_logic_vector(to_unsigned(i,3)); cycles(9);
            if i = 1 or i = 2 or i = 4 then
                check(valid = '1' and invalid = '0', "One-hot code rejected");
                latch_en <= '1'; cycles; latch_en <= '0';
                check(saved = sw, "Valid selection not latched");
            else
                check(valid = '0' and invalid = '1', "Invalid speed not flagged");
                latch_en <= '1'; cycles; latch_en <= '0';
            end if;
        end loop;
        check(saved = "100", "Invalid latch or switch changes altered saved speed");
        sw <= "001"; cycles(9);
        sw <= "011"; cycles; sw <= "010";
        for i in 1 to 9 loop
            cycles; check(invalid = '0', "Transient invalid code was flagged");
        end loop;
        check(valid = '1' and live = "010" and saved = "100", "Stable switch update or latch isolation");
        reset <= '1'; cycles; check(saved = "001", "Reset default must be easy");
        if errors = 0 then
            report "tb_SelectSpeed: PASS" severity note;
        else
            report "tb_SelectSpeed: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
