-- File: tb_CaptureResult.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of CaptureResult.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_CaptureResult is end tb_CaptureResult;
architecture test of tb_CaptureResult is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal clr1, clr2, flag1, flag2, stop : std_logic := '0';
    signal digit, d1, d2 : std_logic_vector(3 downto 0) := "0000";
    signal v1, v2 : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    p1 : entity work.CaptureResult port map (clk, reset, clr1, flag1, stop, digit, d1, v1);
    p2 : entity work.CaptureResult port map (clk, reset, clr2, flag2, stop, digit, d2, v2);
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
        cycles; reset <= '0'; digit <= "0111"; stop <= '1'; cycles;
        check(v1 = '0' and v2 = '0', "Unflagged stop captured");
        flag1 <= '1'; cycles; check(d1 = "0111" and v1 = '1', "P1 capture");
        stop <= '0'; digit <= "0010"; cycles; check(d1 = "0111", "Input changed saved result");
        stop <= '1'; flag2 <= '1'; cycles;
        check(d1 = "0111" and v1 = '1', "Second capture overwritten");
        check(d2 = "0010" and v2 = '1', "P2 capture");
        clr2 <= '1'; cycles;
        check(d2 = "0000" and v2 = '0', "Clear must beat capture");
        check(d1 = "0111" and v1 = '1', "P2 clear affected P1");
        stop <= '0'; clr1 <= '1'; cycles; check(d1 = "0000" and v1 = '0', "Clear alone");
        clr1 <= '0'; clr2 <= '0'; stop <= '1'; cycles;
        reset <= '1'; cycles; check(d1 = "0000" and d2 = "0000" and v1 = '0' and v2 = '0', "Reset beats capture");
        if errors = 0 then
            report "tb_CaptureResult: PASS" severity note;
        else
            report "tb_CaptureResult: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
