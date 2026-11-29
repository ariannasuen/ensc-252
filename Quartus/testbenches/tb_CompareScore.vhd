-- File: tb_CompareScore.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of CompareScore.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_CompareScore is end tb_CompareScore;
architecture test of tb_CompareScore is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal en : std_logic := '0';
    signal target, p1, p2, s1, s2 : std_logic_vector(3 downto 0) := "0000";
    signal w1, w2, tie : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.CompareScore port map (clk, reset, en, target, p1, p2, s1, s2, w1, w2, tie);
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
        procedure case_score(t,a,b : natural) is
            variable e1,e2 : natural;
        begin
            target <= std_logic_vector(to_unsigned(t,4)); p1 <= std_logic_vector(to_unsigned(a,4)); p2 <= std_logic_vector(to_unsigned(b,4));
            e1 := abs(a-t); e2 := abs(b-t); cycles;
            check(s1 = std_logic_vector(to_unsigned(e1,4)) and s2 = std_logic_vector(to_unsigned(e2,4)), "Absolute error mismatch");
            if e1 < e2 then check((w1 & w2 & tie) = "100", "P1 win flags");
            elsif e2 < e1 then check((w1 & w2 & tie) = "010", "P2 win flags");
            else check((w1 & w2 & tie) = "001", "Tie flags"); end if;
        end procedure;

    begin
        cycles; reset <= '0'; en <= '1';
        case_score(5,5,8); case_score(5,8,5); case_score(5,3,7);
        case_score(5,5,5); case_score(0,9,1);
        for t in 0 to 9 loop
            for a in 0 to 9 loop
                for b in 0 to 9 loop case_score(t,a,b); end loop;
            end loop;
        end loop;
        en <= '0'; cycles; check(s1 = "0000" and s2 = "0000" and (w1 & w2 & tie) = "000", "Disabled outputs");
        en <= '1'; reset <= '1'; cycles; check((w1 & w2 & tie) = "000" and s1 = "0000" and s2 = "0000", "Reset outputs");
        if errors = 0 then
            report "tb_CompareScore: PASS" severity note;
        else
            report "tb_CompareScore: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
