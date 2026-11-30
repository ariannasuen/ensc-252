-- File: tb_ClockSpeed.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test ClockSpeed
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "OddThing_tb.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_ClockSpeed IS
END tb_ClockSpeed ;

ARCHITECTURE test OF tb_ClockSpeed IS

    COMPONENT ClockSpeed IS
        GENERIC ( N      : INTEGER := 27 ;
                  easy   : INTEGER := 24 ;
                  medium : INTEGER := 23 ;
                  hard   : INTEGER := 22 ) ;
        PORT    ( clk         : IN  STD_LOGIC ;
                  reset       : IN  STD_LOGIC ;
                  enable      : IN  STD_LOGIC ;
                  speedselect : IN  STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
                  speed       : OUT STD_LOGIC ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset     : STD_LOGIC := '1' ;
    SIGNAL run_en    : STD_LOGIC := '0' ;
    SIGNAL sel       : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) := "001" ;
    SIGNAL raw_speed : STD_LOGIC := '0' ;
    SIGNAL previous  : STD_LOGIC := '0' ;
    SIGNAL tick      : STD_LOGIC := '0' ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;
 
 -- smaller generic values = faster times for simulation
    DUT : ClockSpeed GENERIC MAP ( N      => 6,
                                  easy   => 3,
                                  medium => 2,
                                  hard   => 1 )
                    PORT MAP    ( clk         => clk,
                                  reset       => reset,
                                  enable      => run_en,
                                  speedselect => sel,
                                  speed       => raw_speed ) ;

 -- edge detection from top level
    PROCESS(clk) BEGIN
        IF clk'EVENT AND clk = '1' THEN
            IF reset = '1' OR run_en = '0' THEN
                previous <= '0' ;
            ELSE
                previous <= raw_speed ;
            END IF ;
        END IF ;
    END PROCESS ;
    tick <= raw_speed AND NOT previous AND run_en ;

    stimulus : PROCESS

        VARIABLE errors               : NATURAL := 0 ;
        VARIABLE test_code            : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
        VARIABLE test_interval        : POSITIVE ;
        VARIABLE test_speed_last      : NATURAL ;
        VARIABLE test_speed_count     : NATURAL ;
        VARIABLE test_speed_prev_tick : STD_LOGIC ;
        VARIABLE passed               : BOOLEAN ;

    BEGIN

        FOR clock_cycle IN 1 TO 2 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        reset <= '0' ;
        FOR speed_number IN 1 TO 4 LOOP
            CASE speed_number IS
-- test 1: easy speed
                WHEN 1 =>
                    test_code := "001" ;
                    test_interval := 16 ;
-- test 2: medium speed
                WHEN 2 =>
                    test_code := "010" ;
                    test_interval := 8 ;
-- test 3: hard speed
                WHEN 3 =>
                    test_code := "100" ;
                    test_interval := 4 ;
-- test 4: invalid speed value
                WHEN OTHERS =>
                    test_code := "111" ;
                    test_interval := 8 ;
            END CASE ;
            test_speed_last := 0 ;
            test_speed_count := 0 ;
            test_speed_prev_tick := '0' ;

-- test 5: count with enable = '0'
    -- should result in no increase in prescaler or tick
            run_en <= '0' ;
            sel <= test_code ;
            FOR clock_cycle IN 1 TO 3 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            passed := raw_speed = '0' AND tick = '0' ;
            ASSERT passed REPORT "Disable did not clear" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;

-- test 6: consistent pulse width
    -- makes sure every pulse lasts one clock cycle only
            run_en <= '1' ;
            FOR i IN 1 TO 3 * test_interval LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                passed := NOT (tick = '1' AND test_speed_prev_tick = '1') ;
                ASSERT passed REPORT "Tick wider than one clock" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;

-- test 7: makes sure first tick happens after one interval
    -- should happen halfway through the period
-- test 8: tick interval speed
    -- each tick should happen consistently to keep speed
-- test 9: missing ticks
    -- makes sure that 2 ticks are generated within a speed's period
                IF tick = '1' THEN
                    IF test_speed_count = 0 THEN
                        passed := i = test_interval ;
                        ASSERT passed REPORT "First tick must follow full interval (known bit-counter mismatch)" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    ELSE
                        passed := i - test_speed_last = test_interval ;
                        ASSERT passed REPORT "Incorrect recurring interval" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                    test_speed_count := test_speed_count + 1 ;
                    test_speed_last := i ;
                END IF ;
                test_speed_prev_tick := tick ;
            END LOOP ;
            passed := test_speed_count >= 2 ;
            ASSERT passed REPORT "Missing ticks" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;

-- test 10: count disabled
    -- prescaler and tick should = '0' for all difficulties
            run_en <= '0' ;
            FOR clock_cycle IN 1 TO 3 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            passed := raw_speed = '0' AND tick = '0' ;
            ASSERT passed REPORT "Disable/reset counter" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;

-- test 11: reset functionality
    -- if reset ='1' at any point, should set prescaler and tick to '0'
        sel <= "001" ;
        run_en <= '1' ;
        FOR clock_cycle IN 1 TO 3 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := raw_speed = '0' AND tick = '0' ;
        ASSERT passed REPORT "Mid-count reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 12: restarting clock after reset
    -- entire test should function the same after a reset
    -- using easy speed
        reset <= '0' ;
        run_en <= '0' ;
        FOR clock_cycle IN 1 TO 3 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;

    -- test 5b
        test_speed_last := 0 ;
        test_speed_count := 0 ;
        test_speed_prev_tick := '0' ;
        run_en <= '0' ;
        sel <= "001" ;
        FOR clock_cycle IN 1 TO 3 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := raw_speed = '0' AND tick = '0' ;
        ASSERT passed REPORT "Disable did not clear" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 6b
        run_en <= '1' ;
        FOR i IN 1 TO 3 * 16 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := NOT (tick = '1' AND test_speed_prev_tick = '1') ;
            ASSERT passed REPORT "Tick wider than one clock" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
                
    -- test 7b
    -- test 8b
    -- test 9b
            IF tick = '1' THEN
                IF test_speed_count = 0 THEN
                    passed := i = 16 ;
                    ASSERT passed REPORT "First tick must follow full interval (known bit-counter mismatch)" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                ELSE
                    passed := i - test_speed_last = 16 ;
                    ASSERT passed REPORT "Incorrect recurring interval" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
                test_speed_count := test_speed_count + 1 ;
                test_speed_last := i ;
            END IF ;
            test_speed_prev_tick := tick ;
        END LOOP ;
        passed := test_speed_count >= 2 ;
        ASSERT passed REPORT "Missing ticks" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

    -- test 10b
        run_en <= '0' ;
        FOR clock_cycle IN 1 TO 3 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := raw_speed = '0' AND tick = '0' ;
        ASSERT passed REPORT "Disable/reset counter" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_ClockSpeed: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_ClockSpeed: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
