-- File: tb_HoldDisplay.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test HoldDisplay
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_HoldDisplay IS
END tb_HoldDisplay ;

ARCHITECTURE test OF tb_HoldDisplay IS

    COMPONENT HoldDisplay IS
        GENERIC ( HOLDCYCLES : POSITIVE := 75_000_000 ) ;
        PORT    ( clk     : IN  STD_LOGIC ;
                  reset   : IN  STD_LOGIC ;
                  clear   : IN  STD_LOGIC ;
                  enable  : IN  STD_LOGIC ;
                  holdend : OUT STD_LOGIC ) ;
    END COMPONENT ;

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset : STD_LOGIC := '1' ;
    SIGNAL clear : STD_LOGIC := '0' ;
    SIGNAL en    : STD_LOGIC := '0' ;
    SIGNAL done  : STD_LOGIC := '0' ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

-- smaller generic value = faster simulation time ( interval time: 1.5s -> 100ns )
    DUT : HoldDisplay GENERIC MAP ( HOLDCYCLES => 5 )
                      PORT MAP    ( clk     => clk,
                                    reset   => reset,
                                    clear   => clear,
                                    enable  => en,
                                    holdend => done ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

-- test 1: interval is correct
        -- after 4 clock cycles, done = '0'
        -- on 5th cycle, done = '1'
        reset <= '0' ;
        en <= '1' ;
        FOR i IN 1 TO 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := done = '0' ;
            ASSERT passed REPORT "Early or wide hold pulse" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '1' ;
        ASSERT passed REPORT "Missing completion at cycle 5" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 2: repeated intervals
    -- after four more cycles, done = '0'
    -- one more cycle, done = '1'
        FOR i IN 1 TO 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := done = '0' ;
            ASSERT passed REPORT "Early or wide hold pulse" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '1' ;
        ASSERT passed REPORT "Missing completion at cycle 5" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 3: enable functionality
    -- if enable = ''0', then done = '0'
        FOR clock_cycle IN 1 TO 2 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        en <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '0' ;
        ASSERT passed REPORT "Disabled" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 4: restart after disable
    -- when enable = '1', done still = '1' on the fith cycle after
        en <= '1' ;
        -- Interval
        FOR i IN 1 TO 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := done = '0' ;
            ASSERT passed REPORT "Early or wide hold pulse" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '1' ;
        ASSERT passed REPORT "Missing completion at cycle 5" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 5: priority: clear > enable
    -- when clear is pressed, done is set = '0' even if enable = '1'
        FOR clock_cycle IN 1 TO 2 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        clear <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '0' ;
        ASSERT passed REPORT "Clear mid-count" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
            
-- test 6: restart ater clear
    --  tests that done still = '1' after five cycles  
        clear <= '0' ;
        -- Interval
        FOR i IN 1 TO 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := done = '0' ;
            ASSERT passed REPORT "Early or wide hold pulse" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '1' ;
        ASSERT passed REPORT "Missing completion at cycle 5" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 7: priority: reset > enable
    -- if reset pressed, done = '0' even if enable = '1'
        FOR clock_cycle IN 1 TO 2 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '0' ;
        ASSERT passed REPORT "Reset mid-count" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 8: restart after reset
    -- done should = '1' after five cycles
        reset <= '0' ;
        -- Interval
        FOR i IN 1 TO 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := done = '0' ;
            ASSERT passed REPORT "Early or wide hold pulse" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '1' ;
        ASSERT passed REPORT "Missing completion at cycle 5" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 9: end of display
    -- when enable = '0', done = '1' and then = '0' as it is disabled
        en <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := done = '0' ;
        ASSERT passed REPORT "Pulse must end" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_HoldDisplay: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_HoldDisplay: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
            
END test ;
