-- File: tb_CompareScore.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test CompareScore
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "OddThing_tb.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_CompareScore IS
END tb_CompareScore ;

ARCHITECTURE test OF tb_CompareScore IS

    COMPONENT CompareScore IS
        PORT    ( clk       : IN  STD_LOGIC ;
                  reset     : IN  STD_LOGIC ;
                  enable    : IN  STD_LOGIC ;
                  target    : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P1capture : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P2capture : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P1score   : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P2score   : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P1win     : OUT STD_LOGIC ;
                  P2win     : OUT STD_LOGIC ;
                  tie       : OUT STD_LOGIC ) ;
    END COMPONENT ;

    TYPE binary4_table IS ARRAY ( 0 TO 15 ) OF STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

    CONSTANT PERIOD : TIME := 20 ns ;

    CONSTANT binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111") ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset  : STD_LOGIC := '1' ;
    SIGNAL en     : STD_LOGIC := '0' ;
    SIGNAL target : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
-- P1 and P2 capture
    SIGNAL p1     : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL p2     : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
-- P1 and P2 score
    SIGNAL s1     : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL s2     : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL w1     : STD_LOGIC ;                                -- P1win
    SIGNAL w2     : STD_LOGIC ;                                -- P2win
    SIGNAL tie    : STD_LOGIC ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    DUT : CompareScore PORT MAP    ( clk       => clk,
                                     reset     => reset,
                                     enable    => en,
                                     target    => target,
                                     P1capture => p1,
                                     P2capture => p2,
                                     P1score   => s1,
                                     P2score   => s2,
                                     P1win     => w1,
                                     P2win     => w2,
                                     tie       => tie ) ;

    stimulus : PROCESS

        VARIABLE errors                 : NATURAL := 0 ;
        VARIABLE test_t,                : NATURAL ;     -- utarget
        VARIABLE test_a                 : NATURAL ;     -- uP1capture
        VARIABLE test_b                 : NATURAL ;     -- uP2capture
        VARIABLE expected_error1        : NATURAL ;     -- P1dif
        VARIABLE expected_error2        : NATURAL ;     -- P2dif
        VARIABLE passed                 : BOOLEAN ;

    BEGIN

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        reset <= '0' ;
        en <= '1' ;
        -- Named cases: P1 win, P2 win, opposite-side tie, exact tie, 0 vs 9.
        FOR named_case IN 1 TO 5 LOOP
            CASE named_case IS
    -- test 1: P1 wins
        -- | 5-5 | = 0 = P1score
        -- | 8-5 | = 3 = P2score
                WHEN 1 =>
                    test_t := 5 ;
                    test_a := 5 ;
                    test_b := 8 ;
    -- test 2: P2 wins
        -- |8-5| = 3 = P1score
        -- |5-5| = 0 = P2score
                WHEN 2 =>
                    test_t := 5 ;
                    test_a := 8 ;
                    test_b := 5 ;
    --test 3: tie
        -- |3-5| = 2 = P1score
        -- |7-5| = 2 = P2score
                WHEN 3 =>
                    test_t := 5 ;
                    test_a := 3 ;
                    test_b := 7 ;
    -- test 4: exact tie
        -- |5-5| = 0 = P1score
        -- |5-5| = 0 = P2score
                WHEN 4 =>
                    test_t := 5 ;
                    test_a := 5 ;
                    test_b := 5 ;
    -- test 5: bounds values
        -- |9-0| = 9 = P1score
        -- |1-0| = 1 = P2score
                WHEN OTHERS =>
                    test_t := 0 ;
                    test_a := 9 ;
                    test_b := 1 ;
            END CASE ;
            target <= binary4(test_t) ;
            p1     <= binary4(test_a) ;
            p2     <= binary4(test_b) ;

        -- P1 absolute error calculations
            IF test_a >= test_t THEN
                expected_error1 := test_a - test_t ;
            ELSE
                expected_error1 := test_t - test_a ;
            END IF ;
        -- P2 absolute error calculations
            IF test_b >= test_t THEN
                expected_error2 := test_b - test_t ;
            ELSE
                expected_error2 := test_t - test_b ;
            END IF ;
                
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := s1 = binary4(expected_error1) AND s2 = binary4(expected_error2) ;
            ASSERT passed REPORT "Absolute error mismatch" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        -- P1 wins
            IF expected_error1 < expected_error2 THEN
                passed := w1 = '1' AND w2 = '0' AND tie = '0' ;
                ASSERT passed REPORT "P1 win flags" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
        -- P2 wins
            ELSIF expected_error2 < expected_error1 THEN
                passed := w1 = '0' AND w2 = '1' AND tie = '0' ;
                ASSERT passed REPORT "P2 win flags" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
        -- tie
            ELSE
                passed := w1 = '0' AND w2 = '0' AND tie = '1' ;
                ASSERT passed REPORT "Tie flags" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
        END LOOP ;

-- test 6: 1000 combinations
    -- 6a: absolute error calculations
    -- 6b: correct P1win, P2win, and tie assignments
        FOR t IN 0 TO 9 LOOP
            FOR a IN 0 TO 9 LOOP
                FOR b IN 0 TO 9 LOOP
                    target <= binary4(t) ;
                    p1     <= binary4(a) ;
                    p2     <= binary4(b) ;
                    IF a >= t THEN
                        expected_error1 := a - t ;
                    ELSE
                        expected_error1 := t - a ;
                    END IF ;
                    IF b >= t THEN
                        expected_error2 := b - t ;
                    ELSE
                        expected_error2 := t - b ;
                    END IF ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    passed := s1 = binary4(expected_error1) AND s2 = binary4(expected_error2) ;
                    ASSERT passed REPORT "Absolute error mismatch" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    IF expected_error1 < expected_error2 THEN
                        passed := w1 = '1' AND w2 = '0' AND tie = '0' ;
                        ASSERT passed REPORT "P1 win flags" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    ELSIF expected_error2 < expected_error1 THEN
                        passed := w1 = '0' AND w2 = '1' AND tie = '0' ;
                        ASSERT passed REPORT "P2 win flags" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    ELSE
                        passed := w1 = '0' AND w2 = '0' AND tie = '1' ;
                        ASSERT passed REPORT "Tie flags" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                END LOOP ;
            END LOOP ;
        END LOOP ;

-- test 7: enable = '0'
    -- s1 and s2 = "0000"
    -- w1. w2 and tie = '0'
        en <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := s1 = "0000" AND s2 = "0000" AND
                  w1 = '0' AND w2 = '0' AND tie = '0' ;
        ASSERT passed REPORT "Disabled outputs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 8: priority: reset > enable
    -- reset should make all outputs = '0' even with enable = '1'
            
        en <= '1' ;
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := w1 = '0' AND w2 = '0' AND tie = '0' AND
                  s1 = "0000" AND s2 = "0000" ;
        ASSERT passed REPORT "Reset outputs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_CompareScore: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_CompareScore: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
            
END test ;
