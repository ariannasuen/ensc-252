-- File: tb_CaptureResult.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test CaptureResult
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "OddThing_tb.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_CaptureResult IS
END tb_CaptureResult ;

ARCHITECTURE test OF tb_CaptureResult IS

    COMPONENT CaptureResult IS
        PORT    ( clk      : IN  STD_LOGIC ;
                  reset    : IN  STD_LOGIC ;
                  clear    : IN  STD_LOGIC ;
                  flag     : IN  STD_LOGIC ;
                  stop     : IN  STD_LOGIC ;
                  sequence : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  capture  : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  valid    : OUT STD_LOGIC ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset : STD_LOGIC := '1' ;
-- clear inputs
    SIGNAL clr1  : STD_LOGIC := '0' ;
    SIGNAL clr2  : STD_LOGIC := '0' ;
-- flag/enable inputs
    SIGNAL flag1 : STD_LOGIC := '0' ;
    SIGNAL flag2 : STD_LOGIC := '0' ;
    SIGNAL stop  : STD_LOGIC := '0' ;
    SIGNAL digit : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
-- stored digits
    SIGNAL d1    : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL d2    : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
-- validity checks
    SIGNAL v1    : STD_LOGIC ;
    SIGNAL v2    : STD_LOGIC ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    P1 : CaptureResult
        PORT MAP    ( clk      => clk,
                      reset    => reset,
                      clear    => clr1,
                      flag     => flag1,
                      stop     => stop,
                      sequence => digit,
                      capture  => d1,
                      valid    => v1 ) ;

    P2 : CaptureResult
        PORT MAP    ( clk      => clk,
                      reset    => reset,
                      clear    => clr2,
                      flag     => flag2,
                      stop     => stop,
                      sequence => digit,
                      capture  => d2,
                      valid    => v2 ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

    -- test 1: capture without flag/enable
        reset <= '0' ;
        digit <= "0111" ;
        stop <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := v1 = '0' AND v2 = '0' ;
        ASSERT passed REPORT "Unflagged stop captured" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 2: P1 capture    
            -- flag1 = '1', so now previous inputs should result in digit being stored
        flag1 <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d1 = "0111" AND v1 = '1' ;
        ASSERT passed REPORT "P1 capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 3: keeping stop value
            -- changing digit when stop is '0' should not affect d1(stored value)
        stop <= '0' ;
        digit <= "0010" ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d1 = "0111" ;
        ASSERT passed REPORT "Input changed saved result" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 4: P2enable on when P1enable still on
            -- d1 should not be overwritten
    -- test 5: P2capture
            -- d2 should have a saved value
        stop <= '1' ;
        flag2 <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d1 = "0111" AND v1 = '1' ;
        ASSERT passed REPORT "Second capture overwritten" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := d2 = "0010" AND v2 = '1' ;
        ASSERT passed REPORT "P2 capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 6: priority: soft reset > capture
            -- clear's output happens even if stop and flag are '1'
    -- test 7: clears are independent
            -- P1's d1 shouldn't be affected by P2's clear
        clr2 <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d2 = "0000" AND v2 = '0' ;
        ASSERT passed REPORT "Clear must beat capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := d1 = "0111" AND v1 = '1' ;
        ASSERT passed REPORT "P2 clear affected P1" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 8: P1clear when stop is '0'
            -- d1 should be reset to "0000"
        stop <= '0' ;
        clr1 <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d1 = "0000" AND v1 = '0' ;
        ASSERT passed REPORT "Clear alone" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 9: priority: hard reset > capture
            -- when both d1 and d2 have values, reset should set them both to "0000"
            -- reset should also set v1 and v2 to '0'
        clr1 <= '0' ;
        clr2 <= '0' ;
        stop <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;  
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := d1 = "0000" AND d2 = "0000" AND v1 = '0' AND v2 = '0' ;
        ASSERT passed REPORT "Reset beats capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_CaptureResult: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_CaptureResult: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
            
    END PROCESS ;
END test ;
