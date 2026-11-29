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

entity tb_CompareScore is end tb_CompareScore;
architecture test of tb_CompareScore is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal en : std_logic := '0';
    signal target, p1, p2, s1, s2 : std_logic_vector(3 downto 0) := "0000";
    signal w1, w2, tie : std_logic;

    type binary4_table is array (0 to 15) of std_logic_vector(3 downto 0);
    constant binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.CompareScore port map (clk, reset, en, target, p1, p2, s1, s2, w1, w2, tie);
    stimulus : process
        variable errors : natural := 0;
        variable test_t, test_a, test_b : natural;
        variable expected_error1 : natural;
        variable expected_error2 : natural;
        variable passed : boolean;
    begin
        wait until clk = '1'; wait for 1 ns;
        reset <= '0';
        en <= '1';
        -- Named cases: P1 win, P2 win, opposite-side tie, exact tie, 0 vs 9.
        for named_case in 1 to 5 loop
            case named_case is
                when 1 =>
                    test_t := 5;
                    test_a := 5;
                    test_b := 8;
                when 2 =>
                    test_t := 5;
                    test_a := 8;
                    test_b := 5;
                when 3 =>
                    test_t := 5;
                    test_a := 3;
                    test_b := 7;
                when 4 =>
                    test_t := 5;
                    test_a := 5;
                    test_b := 5;
                when others =>
                    test_t := 0;
                    test_a := 9;
                    test_b := 1;
            end case;
            -- Case score
            target <= binary4(test_t);
            p1 <= binary4(test_a);
            p2 <= binary4(test_b);
            if test_a >= test_t then
                expected_error1 := test_a-test_t;
            else
                expected_error1 := test_t-test_a;
            end if;
            if test_b >= test_t then
                expected_error2 := test_b-test_t;
            else
                expected_error2 := test_t-test_b;
            end if;
            wait until clk = '1'; wait for 1 ns;
            passed := s1 = binary4(expected_error1) and s2 = binary4(expected_error2);
            assert passed report "Absolute error mismatch" severity error;
            if not passed then errors := errors + 1; end if;
            if expected_error1 < expected_error2 then
                passed := (w1 & w2 & tie) = "100";
                assert passed report "P1 win flags" severity error;
                if not passed then errors := errors + 1; end if;
            elsif expected_error2 < expected_error1 then
                passed := (w1 & w2 & tie) = "010";
                assert passed report "P2 win flags" severity error;
                if not passed then errors := errors + 1; end if;
            else
                passed := (w1 & w2 & tie) = "001";
                assert passed report "Tie flags" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
        end loop;
        for t in 0 to 9 loop
            for a in 0 to 9 loop
                for b in 0 to 9 loop
                    -- Case score
                    target <= binary4(t);
                    p1 <= binary4(a);
                    p2 <= binary4(b);
                    if a >= t then
                        expected_error1 := a-t;
                    else
                        expected_error1 := t-a;
                    end if;
                    if b >= t then
                        expected_error2 := b-t;
                    else
                        expected_error2 := t-b;
                    end if;
                    wait until clk = '1'; wait for 1 ns;
                    passed := s1 = binary4(expected_error1) and s2 = binary4(expected_error2);
                    assert passed report "Absolute error mismatch" severity error;
                    if not passed then errors := errors + 1; end if;
                    if expected_error1 < expected_error2 then
                        passed := (w1 & w2 & tie) = "100";
                        assert passed report "P1 win flags" severity error;
                        if not passed then errors := errors + 1; end if;
                    elsif expected_error2 < expected_error1 then
                        passed := (w1 & w2 & tie) = "010";
                        assert passed report "P2 win flags" severity error;
                        if not passed then errors := errors + 1; end if;
                    else
                        passed := (w1 & w2 & tie) = "001";
                        assert passed report "Tie flags" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                end loop;
            end loop;
        end loop;
        en <= '0';
        wait until clk = '1'; wait for 1 ns;
        passed := s1 = "0000" and s2 = "0000" and (w1 & w2 & tie) = "000";
        assert passed report "Disabled outputs" severity error;
        if not passed then errors := errors + 1; end if;
        en <= '1';
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := (w1 & w2 & tie) = "000" and s1 = "0000" and s2 = "0000";
        assert passed report "Reset outputs" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_CompareScore: PASS" severity note;
        else
            report "tb_CompareScore: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
