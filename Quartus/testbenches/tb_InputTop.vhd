-- File: tb_InputTop.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test ReactionTimer input cases
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_InputTop IS
END tb_InputTop ;

ARCHITECTURE test OF tb_InputTop IS

    COMPONENT ReactionTimer IS
        GENERIC ( EASYSPEED   : POSITIVE := 24 ;
                  MEDIUMSPEED : POSITIVE := 23 ;
                  HARDSPEED   : POSITIVE := 22 ;
                  DEBOUNCE    : POSITIVE := 500_000 ;
                  HOLDCYCLES  : POSITIVE := 75_000_000 ;
                  LFSRSEED    : STD_LOGIC_VECTOR(15 DOWNTO 0) := "1010110011100001" ) ;
        PORT ( CLOCK_50 : IN  STD_LOGIC ;
               KEY      : IN  STD_LOGIC_VECTOR(3 DOWNTO 0) ;
               SW       : IN  STD_LOGIC_VECTOR(9 DOWNTO 0) ;
               LEDR     : OUT STD_LOGIC_VECTOR(9 DOWNTO 0) ;
               HEX0, HEX1, HEX2, HEX3, HEX4, HEX5 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0) ) ;
    END COMPONENT ;

    TYPE glyph_table IS ARRAY (0 TO 31) OF STD_LOGIC_VECTOR(6 DOWNTO 0) ;
    CONSTANT glyph : glyph_table := (
        "1000000", "1111001", "0100100", "0110000",
        "0011001", "0010010", "0000010", "1111000",
        "0000000", "0011000", "0001000", "0000110",
        "0010000", "1111001", "1000111", "1001000",
        "0011100", "0001100", "0101111", "0010010",
        "1001110", "1000001", "0011001", "0111111",
        "0110111", "0100001", "0001001", "1111111",
        "1111111", "1111111", "1111111", "1111111") ;

    CONSTANT PERIOD : TIME := 20 ns ;
    CONSTANT DB : POSITIVE := 4 ;
    CONSTANT LIMIT : TIME := 20 us ;
    CONSTANT SCREEN_BLANK  : STD_LOGIC_VECTOR(41 DOWNTO 0) := (OTHERS => '1') ;
    CONSTANT SCREEN_PROMPT : STD_LOGIC_VECTOR(41 DOWNTO 0) := glyph(19)&glyph(17)&glyph(24)&glyph(23)&glyph(23)&glyph(23) ;
    CONSTANT SCREEN_ERROR  : STD_LOGIC_VECTOR(41 DOWNTO 0) := glyph(19)&glyph(17)&glyph(24)&glyph(11)&glyph(18)&glyph(18) ;
    CONSTANT SCREEN_EASY   : STD_LOGIC_VECTOR(41 DOWNTO 0) := glyph(19)&glyph(17)&glyph(24)&glyph(11)&glyph(10)&glyph(19) ;
    CONSTANT SCREEN_P1     : STD_LOGIC_VECTOR(41 DOWNTO 0) := glyph(17)&glyph(1)&glyph(17)&glyph(14)&glyph(10)&glyph(22) ;
    CONSTANT SCREEN_P2     : STD_LOGIC_VECTOR(41 DOWNTO 0) := glyph(17)&glyph(2)&glyph(17)&glyph(14)&glyph(10)&glyph(22) ;
    CONSTANT TARGET_PREFIX : STD_LOGIC_VECTOR(34 DOWNTO 0) := glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) ;
    CONSTANT P1_GOT        : STD_LOGIC_VECTOR(34 DOWNTO 0) := glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) ;
    CONSTANT P2_GOT        : STD_LOGIC_VECTOR(34 DOWNTO 0) := glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) ;

    SIGNAL clk : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;
    SIGNAL key : STD_LOGIC_VECTOR(3 DOWNTO 0) := "1111" ;
    SIGNAL sw  : STD_LOGIC_VECTOR(9 DOWNTO 0) := "0000000001" ;
    SIGNAL leds : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
    SIGNAL h0, h1, h2, h3, h4, h5 : STD_LOGIC_VECTOR(6 DOWNTO 0) ;
    SIGNAL hexbus : STD_LOGIC_VECTOR(41 DOWNTO 0) ;
    SIGNAL hex_digit, current_led : INTEGER := -1 ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

-- smalller generic values = faster simulation time
    DUT : ReactionTimer GENERIC MAP ( EASYSPEED => 5, 
                                      MEDIUMSPEED => 4, 
                                      HARDSPEED => 3,
                                      DEBOUNCE => DB, 
                                      HOLDCYCLES => 24,
                                      LFSRSEED => "1010110011100001" )
                        PORT MAP    ( CLOCK_50 => clk, 
                                      KEY => key, 
                                      SW => sw, 
                                      LEDR => leds,
                                      HEX0 => h0, 
                                      HEX1 => h1, 
                                      HEX2 => h2,
                                      HEX3 => h3, 
                                      HEX4 => h4,
                                      HEX5 => h5 ) ;

    hexbus <= h5 & h4 & h3 & h2 & h1 & h0 ;

    WITH h0 SELECT
        hex_digit <= 0 WHEN "1000000", 
                     1 WHEN "1111001",
                     2 WHEN "0100100", 
                     3 WHEN "0110000",
                     4 WHEN "0011001", 
                     5 WHEN "0010010",
                     6 WHEN "0000010", 
                     7 WHEN "1111000",
                     8 WHEN "0000000", 
                     9 WHEN "0011000",
                    -1 WHEN OTHERS ;

    WITH leds SELECT
        current_led <= 0 WHEN "0000000001", 
                       1 WHEN "0000000010",
                       2 WHEN "0000000100", 
                       3 WHEN "0000001000",
                       4 WHEN "0000010000", 
                       5 WHEN "0000100000",
                       6 WHEN "0001000000", 
                       7 WHEN "0010000000",
                       8 WHEN "0100000000", 
                       9 WHEN "1000000000",
                      -1 WHEN OTHERS ;

    stimulus : PROCESS
        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;
        VARIABLE first_digit, previous_digit : INTEGER ;
        VARIABLE previous_leds, saved_leds : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
        VARIABLE step_start, delta_t : TIME ;

    BEGIN

-- test 1: hard reset
    -- reset is pressed for 5 clock cycles
    -- and then released. screen = "SP=---"
        key <= "0111" ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_BLANK AND leds = "0000000000" ;
        ASSERT passed REPORT "Hard reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        FOR clock_cycle IN 1 TO DB + 8 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Speed prompt" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 2: invalid speed inputs
    -- speed is invalid, once confirm is pressed, screen = "SP=Err"
    -- speed is valid, when confirm is pressed, screen = "SP=EAS"
            -- then TARGETDISP state, screen = "tArg="
            -- then P1READY state, screen = "P1PLAY"
        sw(2 DOWNTO 0) <= "011" ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus = SCREEN_ERROR ;
        END LOOP ;
        passed := hexbus = SCREEN_ERROR ;
        ASSERT passed REPORT "Invalid speed rejected" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        sw(2 DOWNTO 0) <= "001" ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus = SCREEN_EASY ;
        END LOOP ;
        passed := hexbus = SCREEN_EASY ;
        ASSERT passed REPORT "Easy speed confirmed" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus(41 DOWNTO 7) = TARGET_PREFIX ;
        END LOOP ;
        passed := hexbus(41 DOWNTO 7) = TARGET_PREFIX AND hex_digit >= 0 ;
        ASSERT passed REPORT "Invalid target screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus = SCREEN_P1 ;
        END LOOP ;
        passed := hexbus = SCREEN_P1 ;
        ASSERT passed REPORT "P1 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 3: player turn
    -- P1READY -> P1PLAY when confirm = '0'
    -- 3a: checks mod-10 counter and its 0-9 digit wraparound 
    -- 3b: speed remains latched
        -- checks that intervals remain "easy" speed intervals and not hard
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO DB + 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN current_led >= 0 ;
        END LOOP ;
        passed := current_led >= 0 ;
        ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        first_digit := current_led ;
        key(0) <= '1' ;
    -- speed is changed to hard mid-game
        sw(2 DOWNTO 0) <= "100" ;
        FOR j IN 1 TO 2 LOOP
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                EXIT WHEN leds /= previous_leds ;
            END LOOP ;
            delta_t := NOW - step_start ;
            passed := leds /= previous_leds AND previous_digit >= 0 AND current_led >= 0 ;
            ASSERT passed REPORT "LED must change and remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            passed := current_led = (previous_digit + 1) MOD 10 ;
            ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        passed := ABS(delta_t - 64 * PERIOD) <= 2 ns ;
        ASSERT passed REPORT "Speed changed during run" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 4: mid-turn soft reset functionality
   -- P1PLAY -> P1READY when KEY(2) = '0' 
        key(2) <= '0' ;
        FOR clock_cycle IN 1 TO DB + 10 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus = SCREEN_P1 ;
        END LOOP ;
        passed := hexbus = SCREEN_P1 ;
        ASSERT passed REPORT "Soft reset must return to P1 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        saved_leds := leds ;
        FOR clock_cycle IN 1 TO 65 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN leds /= saved_leds ;
        END LOOP ;
        passed := leds = saved_leds ;
        ASSERT passed REPORT "Soft reset must stop sequence" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(2) <= '1' ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO DB + 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN current_led >= 0 ;
        END LOOP ;
        passed := current_led >= 0 ;
        ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Soft reset changed start digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;

-- test 5: P1 capture
    -- if led is 3, then when P1 presses stop, their capture should be 3
    -- screen should say "P1got3"
    -- then P1RESULT -> P2READY
        FOR j IN 1 TO 10 LOOP
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                EXIT WHEN leds /= previous_leds ;
            END LOOP ;
            delta_t := NOW - step_start ;
            passed := leds /= previous_leds AND previous_digit >= 0 AND current_led >= 0 ;
            ASSERT passed REPORT "LED must change and remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            passed := current_led = (previous_digit + 1) MOD 10 ;
            ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            EXIT WHEN current_led = 3 ;
        END LOOP ;
        passed := current_led = 3 ;
        ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '0' ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus(41 DOWNTO 7) = P1_GOT ;
        END LOOP ;
        passed := hexbus(41 DOWNTO 7) = P1_GOT AND hex_digit = 3 ;
        ASSERT passed REPORT "Incorrect GOT screen or captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := current_led = 3 ;
        ASSERT passed REPORT "Captured LED mismatch" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus = SCREEN_P2 ;
        END LOOP ;
        passed := hexbus = SCREEN_P2 ;
        ASSERT passed REPORT "P2 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 6: stop button functionality
    -- 6a: held stop
        -- P2's turn while P1 holds stop
        -- P2PLAY sequence should still run even when stop =  '1'
    -- 6b: button bounce
        -- "cleans" input so that P2capture = '4'
        -- screen = "P2got4"
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO DB + 4 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN current_led >= 0 ;
        END LOOP ;
        passed := current_led >= 0 ;
        ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        FOR j IN 1 TO 2 LOOP
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                EXIT WHEN leds /= previous_leds ;
            END LOOP ;
            delta_t := NOW - step_start ;
            passed := leds /= previous_leds AND previous_digit >= 0 AND current_led >= 0 ;
            ASSERT passed REPORT "LED must change and remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            passed := current_led = (previous_digit + 1) MOD 10 ;
            ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        passed := hexbus = SCREEN_P2 ;
        ASSERT passed REPORT "Held Stop captured P2" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        FOR j IN 1 TO 10 LOOP
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                EXIT WHEN leds /= previous_leds ;
            END LOOP ;
            delta_t := NOW - step_start ;
            passed := leds /= previous_leds AND previous_digit >= 0 AND current_led >= 0 ;
            ASSERT passed REPORT "LED must change and remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            passed := current_led = (previous_digit + 1) MOD 10 ;
            ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            EXIT WHEN current_led = 4 ;
        END LOOP ;
        passed := current_led = 4 ;
        ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        key(1) <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        key(1) <= '0' ;
        FOR clock_cycle IN 1 TO LIMIT_CYCLES LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            EXIT WHEN hexbus(41 DOWNTO 7) = P2_GOT ;
        END LOOP ;
        passed := hexbus(41 DOWNTO 7) = P2_GOT AND hex_digit = 4 ;
        ASSERT passed REPORT "Incorrect GOT screen or captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := current_led = 4 ;
        ASSERT passed REPORT "Captured LED mismatch" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 7: priority: hard reset > soft reset > stop
    -- key = "0001" so reset, clear, and stop pressed at same time, then key = "1111", so buttons are released
    -- reset has priority, so screen should = "SP=---"
        key <= "0001" ;
        FOR clock_cycle IN 1 TO 8 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_BLANK AND leds = "0000000000" ;
        ASSERT passed REPORT "Hard reset priority" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        FOR clock_cycle IN 1 TO DB + 8 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Return to speed prompt" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        IF errors = 0 THEN
            REPORT "tb_InputTop: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_InputTop: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
            
END test ;
