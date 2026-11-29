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
        variable passed : boolean;
    begin
        wait for 1 ns;
        passed := rst = '1';
        assert passed report "Power-up reset must assert without a press" severity error;
        if not passed then errors := errors + 1; end if;
        wait until clk = '1'; wait for 1 ns;
        passed := rst = '1';
        assert passed report "Release edge 1" severity error;
        if not passed then errors := errors + 1; end if;
        wait until clk = '1'; wait for 1 ns;
        passed := rst = '0';
        assert passed report "Release edge 2" severity error;
        if not passed then errors := errors + 1; end if;
        wait for 3 ns;
        rawrst <= '0';
        wait for 1 ns;
        passed := rst = '1';
        assert passed report "Asynchronous assertion before next clock" severity error;
        if not passed then errors := errors + 1; end if;
        rawrst <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := rst = '1';
        assert passed report "First release clock" severity error;
        if not passed then errors := errors + 1; end if;
        rawrst <= '0';
        wait for 2 ns;
        passed := rst = '1';
        assert passed report "Release bounce must not deassert reset" severity error;
        if not passed then errors := errors + 1; end if;
        rawrst <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := rst = '1';
        assert passed report "Bounce restarts synchronizer" severity error;
        if not passed then errors := errors + 1; end if;
        wait until clk = '1'; wait for 1 ns;
        passed := rst = '0';
        assert passed report "Second stable clock releases reset" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_SyncReset: PASS" severity note;
        else
            report "tb_SyncReset: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
