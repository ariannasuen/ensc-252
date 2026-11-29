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

    type binary3_table is array (0 to 7) of std_logic_vector(2 downto 0);
    constant binary3 : binary3_table := (
        "000", "001", "010", "011", "100", "101", "110", "111");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.SelectSpeed generic map (STABLECYCLES => 4)
        port map (clk, reset, sw, latch_en, valid, invalid, live, saved);
    stimulus : process
        variable errors : natural := 0;
        variable passed : boolean;
    begin
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        reset <= '0';
        for i in 0 to 7 loop
            sw <= binary3(i);
            for clock_cycle in 1 to 9 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            if i = 1 or i = 2 or i = 4 then
                passed := valid = '1' and invalid = '0';
                assert passed report "One-hot code rejected" severity error;
                if not passed then errors := errors + 1; end if;
                latch_en <= '1';
                wait until clk = '1'; wait for 1 ns;
                latch_en <= '0';
                passed := saved = sw;
                assert passed report "Valid selection not latched" severity error;
                if not passed then errors := errors + 1; end if;
            else
                passed := valid = '0' and invalid = '1';
                assert passed report "Invalid speed not flagged" severity error;
                if not passed then errors := errors + 1; end if;
                latch_en <= '1';
                wait until clk = '1'; wait for 1 ns;
                latch_en <= '0';
            end if;
        end loop;
        passed := saved = "100";
        assert passed report "Invalid latch or switch changes altered saved speed" severity error;
        if not passed then errors := errors + 1; end if;
        sw <= "001";
        for clock_cycle in 1 to 9 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        sw <= "011";
        wait until clk = '1'; wait for 1 ns;
        sw <= "010";
        for i in 1 to 9 loop
            wait until clk = '1'; wait for 1 ns;
            passed := invalid = '0';
            assert passed report "Transient invalid code was flagged" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        passed := valid = '1' and live = "010" and saved = "100";
        assert passed report "Stable switch update or latch isolation" severity error;
        if not passed then errors := errors + 1; end if;
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := saved = "001";
        assert passed report "Reset default must be easy" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_SelectSpeed: PASS" severity note;
        else
            report "tb_SelectSpeed: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
