-- File: tb_NumberCycle.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test NumberCycle
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_NumberCycle IS
END tb_NumberCycle ;

ARCHITECTURE test OF tb_NumberCycle IS

    COMPONENT NumberCycle IS
        PORT    ( clk        : IN  STD_LOGIC ;
                  reset      : IN  STD_LOGIC ;
                  load       : IN  STD_LOGIC ;
                  startdigit : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  enable     : IN  STD_LOGIC ;
                  stoptick   : IN  STD_LOGIC ;
                  stop       : IN  STD_LOGIC ;
                  digit      : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ) ;
    END COMPONENT ;

    TYPE binary4_table IS ARRAY ( 0 TO 15 ) OF STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

    CONSTANT PERIOD : TIME := 20 ns ;

    CONSTANT binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111") ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset      : STD_LOGIC := '1' ;
    SIGNAL load       : STD_LOGIC := '0' ;
    SIGNAL en         : STD_LOGIC := '0' ;
    SIGNAL tick       : STD_LOGIC := '0' ;
    SIGNAL stop       : STD_LOGIC := '0' ;
    SIGNAL startdigit : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL digit      : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    DUT : NumberCycle PORT MAP  ( clk        => clk,
                                  reset      => reset,
                                  load       => load,
                                  startdigit => startdigit,
                                  enable     => en,
                                  stoptick   => tick,
                                  stop       => stop,
                                  digit      => digit ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        reset <= '0' ;

-- test 1: load at every startdigit possibility
        FOR i IN 0 TO 9 LOOP
            startdigit <= binary4(i) ;
            load <= '1' ;
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            load <= '0' ;
            passed := digit = startdigit ;
            ASSERT passed REPORT "Load start digit" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;

-- test 2: enable functinality
    -- counter should = '0' when enable = '0'
            tick <= '1' ;
            FOR clock_cycle IN 1 TO 2 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            passed := digit = startdigit ;
            ASSERT passed REPORT "Disabled counter moved" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;

-- test 3: digit wraparound
    -- when couunter = 9. counter = 0 on next increment
        startdigit <= "0000" ;
        load <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        load <= '0' ;
        en <= '1' ;
    -- check input after 21 clock cycles
        FOR i IN 1 TO 21 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := digit = binary4(i MOD 10) ;
            ASSERT passed REPORT "Decimal wrap or increment error" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;

-- test 4: priority: stop > tick
    -- when stop = '1', counter doesn't increment even when tck = '1'
        stop <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := digit = "0001" ;
        ASSERT passed REPORT "Stop must beat tick" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 5: priority: load > stop > tick
    -- when load = '1', startdigit is loaded even if stop and tick = '1'
        load <= '1' ;
        startdigit <= "1001" ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := digit = "1001" ;
        ASSERT passed REPORT "Load must beat stop and tick" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 6: priority: reset > load > stop > tick
    -- when reset = '1', digit = "0000" even if load and stop and tick = '1'
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := digit = "0000" ;
        ASSERT passed REPORT "Reset must beat every control" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_NumberCycle: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_NumberCycle: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
            
END test ;
