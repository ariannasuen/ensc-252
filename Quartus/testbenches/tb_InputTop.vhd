-- File: tb_InputTop.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test major ReactionTimer input cases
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

    dut : ReactionTimer
        GENERIC MAP ( EASYSPEED => 5, MEDIUMSPEED => 4, HARDSPEED => 3,
                      DEBOUNCE => DB, HOLDCYCLES => 24,
                      LFSRSEED => "1010110011100001" )
        PORT MAP ( CLOCK_50 => clk, KEY => key, SW => sw, LEDR => leds,
                   HEX0 => h0, HEX1 => h1, HEX2 => h2,
                   HEX3 => h3, HEX4 => h4, HEX5 => h5 ) ;

    hexbus <= h5 & h4 & h3 & h2 & h1 & h0 ;

    WITH h0 SELECT
        hex_digit <= 0 WHEN "1000000", 1 WHEN "1111001",
                     2 WHEN "0100100", 3 WHEN "0110000",
                     4 WHEN "0011001", 5 WHEN "0010010",
                     6 WHEN "0000010", 7 WHEN "1111000",
                     8 WHEN "0000000", 9 WHEN "0011000",
                    -1 WHEN OTHERS ;

    WITH leds SELECT
        current_led <= 0 WHEN "0000000001", 1 WHEN "0000000010",
                       2 WHEN "0000000100", 3 WHEN "0000001000",
                       4 WHEN "0000010000", 5 WHEN "0000100000",
                       6 WHEN "0001000000", 7 WHEN "0010000000",
                       8 WHEN "0100000000", 9 WHEN "1000000000",
                      -1 WHEN OTHERS ;

    stimulus : PROCESS
        VARIABLE errors : NATURAL := 0 ;
        VARIABLE first_digit : INTEGER ;
        VARIABLE saved_leds : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
        VARIABLE delta_t : TIME ;

        PROCEDURE check ( condition : IN BOOLEAN ; msg : IN STRING ) IS
        BEGIN
            ASSERT condition REPORT msg SEVERITY ERROR ;
            IF NOT condition THEN
                errors := errors + 1 ;
            END IF ;
        END PROCEDURE ;

        PROCEDURE wait_cycles ( count : IN POSITIVE ) IS
        BEGIN
            FOR i IN 1 TO count LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
        END PROCEDURE ;

        PROCEDURE expect_screen ( expected : IN STD_LOGIC_VECTOR ; msg : IN STRING ) IS
        BEGIN
            IF hexbus /= expected THEN
                WAIT UNTIL hexbus = expected FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            check(hexbus = expected, msg) ;
        END PROCEDURE ;

        PROCEDURE wait_first_led IS
        BEGIN
            wait_cycles(DB + 4) ;
            IF current_led < 0 THEN
                WAIT UNTIL current_led >= 0 FOR LIMIT ;
                WAIT FOR 1 ns ;
            END IF ;
            check(current_led >= 0, "First run LED must be one-hot") ;
        END PROCEDURE ;

        PROCEDURE next_led IS
            VARIABLE old_leds : STD_LOGIC_VECTOR(9 DOWNTO 0) ;
            VARIABLE old_digit : INTEGER ;
            VARIABLE start_time : TIME ;
        BEGIN
            old_leds := leds ;
            old_digit := current_led ;
            start_time := NOW ;
            WAIT UNTIL leds /= old_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            delta_t := NOW - start_time ;
            check(leds /= old_leds AND old_digit >= 0 AND current_led >= 0,
                  "LED must change and remain one-hot") ;
            check(current_led = (old_digit + 1) MOD 10, "LED order/wrap") ;
        END PROCEDURE ;

        PROCEDURE seek_digit ( wanted : IN INTEGER ) IS
        BEGIN
            FOR i IN 1 TO 10 LOOP
                next_led ;
                EXIT WHEN current_led = wanted ;
            END LOOP ;
            check(current_led = wanted, "Desired stop digit not reached") ;
        END PROCEDURE ;

        PROCEDURE expect_got ( prefix : IN STD_LOGIC_VECTOR ; wanted : IN INTEGER ) IS
        BEGIN
            IF hexbus(41 DOWNTO 7) /= prefix THEN
                WAIT UNTIL hexbus(41 DOWNTO 7) = prefix FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            check(hexbus(41 DOWNTO 7) = prefix AND hex_digit = wanted,
                  "Incorrect GOT screen or captured digit") ;
            check(current_led = wanted, "Captured LED mismatch") ;
        END PROCEDURE ;

    BEGIN
        -- Test 1: Hard reset and release
        key <= "0111" ;
        wait_cycles(5) ;
        check(hexbus = SCREEN_BLANK AND leds = "0000000000", "Hard reset") ;
        key <= "1111" ;
        wait_cycles(DB + 8) ;
        expect_screen(SCREEN_PROMPT, "Reset release") ;

        -- Test 2: Reject one invalid speed, then accept easy
        sw(2 DOWNTO 0) <= "011" ;
        wait_cycles(DB + 6) ;
        key(0) <= '0' ;
        wait_cycles(5) ;
        key(0) <= '1' ;
        expect_screen(SCREEN_ERROR, "Invalid speed rejected") ;
        wait_cycles(DB + 6) ;
        sw(2 DOWNTO 0) <= "001" ;
        wait_cycles(DB + 6) ;
        key(0) <= '0' ;
        wait_cycles(5) ;
        key(0) <= '1' ;
        expect_screen(SCREEN_EASY, "Easy speed confirmed") ;
        IF hexbus(41 DOWNTO 7) /= TARGET_PREFIX THEN
            WAIT UNTIL hexbus(41 DOWNTO 7) = TARGET_PREFIX FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        check(hexbus(41 DOWNTO 7) = TARGET_PREFIX AND hex_digit >= 0,
              "Invalid target screen") ;
        expect_screen(SCREEN_P1, "P1 ready") ;

        -- Test 3: Start P1, check LED order and locked speed
        key(0) <= '0' ;
        wait_first_led ;
        first_digit := current_led ;
        key(0) <= '1' ;
        sw(2 DOWNTO 0) <= "100" ;
        next_led ;
        next_led ;
        check(ABS(delta_t - 64 * PERIOD) <= 2 ns, "Speed changed during run") ;

        -- Test 4: Soft reset during P1 run, then restart
        key(2) <= '0' ;
        wait_cycles(DB + 10) ;
        expect_screen(SCREEN_P1, "Soft reset must return to P1 ready") ;
        saved_leds := leds ;
        WAIT UNTIL leds /= saved_leds FOR 65 * PERIOD ;
        check(leds = saved_leds, "Soft reset must stop sequence") ;
        key(2) <= '1' ;
        wait_cycles(DB + 6) ;
        key(0) <= '0' ;
        wait_first_led ;
        check(current_led >= 0 AND current_led = first_digit, "Soft reset changed start digit") ;
        key(0) <= '1' ;

        -- Test 5: P1 captures digit 3; keep Stop held
        seek_digit(3) ;
        key(1) <= '0' ;
        expect_got(P1_GOT, 3) ;
        expect_screen(SCREEN_P2, "P2 ready") ;

        -- Test 6: Held Stop must not stop P2; bouncing Stop captures 4
        key(0) <= '0' ;
        wait_first_led ;
        key(0) <= '1' ;
        next_led ;
        next_led ;
        check(hexbus = SCREEN_P2, "Held Stop captured P2") ;
        key(1) <= '1' ;
        wait_cycles(DB + 6) ;
        seek_digit(4) ;
        key(1) <= '0' ;
        wait_cycles(1) ;
        key(1) <= '1' ;
        wait_cycles(1) ;
        key(1) <= '0' ;
        expect_got(P2_GOT, 4) ;

        -- Test 7: Hard reset with other buttons active
        key <= "0001" ;
        wait_cycles(8) ;
        check(hexbus = SCREEN_BLANK AND leds = "0000000000", "Hard reset priority") ;
        key <= "1111" ;
        wait_cycles(DB + 8) ;
        expect_screen(SCREEN_PROMPT, "Return to speed prompt") ;

        IF errors = 0 THEN
            REPORT "tb_InputTop: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_InputTop: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
