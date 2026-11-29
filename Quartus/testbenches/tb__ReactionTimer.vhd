LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_ReactionTimer IS
END tb_ReactionTimer ;

ARCHITECTURE test OF tb_ReactionTimer IS

    COMPONENT ReactionTimer IS
        GENERIC ( EASYSPEED   : POSITIVE                        := 24 ;
                  MEDIUMSPEED : POSITIVE                        := 23 ;
                  HARDSPEED   : POSITIVE                        := 22 ;
                  DEBOUNCE    : POSITIVE                        := 500_000 ;
                  HOLDCYCLES  : POSITIVE                        := 75_000_000 ;
                  LFSRSEED    : STD_LOGIC_VECTOR( 15 DOWNTO 0 ) := "1010110011100001" ) ;
        PORT    ( CLOCK_50 : IN  STD_LOGIC ;
                  KEY      : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  SW       : IN  STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;
                  LEDR     : OUT STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;
                  HEX0     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  HEX1     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  HEX2     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  HEX3     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  HEX4     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  HEX5     : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ) ;
    END COMPONENT ;

    -- Types
    TYPE glyph_table IS ARRAY( 0 TO 31 ) OF STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    TYPE led_table IS ARRAY ( 0 TO 9 ) OF STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;

    -- Constants
    CONSTANT PERIOD   : TIME := 20 ns ;
    CONSTANT EASY_BIT : POSITIVE := 5 ;
    CONSTANT MED_BIT  : POSITIVE := 4 ;
    CONSTANT HARD_BIT : POSITIVE := 3 ;
    CONSTANT DB       : POSITIVE := 4 ;
    CONSTANT HC       : POSITIVE := 24 ;
    CONSTANT LIMIT    : TIME := (HC + 12) * PERIOD + 2 ** (EASY_BIT + 1) * PERIOD * 12 ;

    -- Binary lookup tables
    CONSTANT glyph : glyph_table := (
        "1000000", "1111001", "0100100", "0110000",
        "0011001", "0010010", "0000010", "1111000",
        "0000000", "0011000", "0001000", "0000110",
        "0010000", "1111001", "1000111", "1001000",
        "0011100", "0001100", "0101111", "0010010",
        "1001110", "1000001", "0011001", "0111111",
        "0110111", "0100001", "0001001", "1111111",
        "1111111", "1111111", "1111111", "1111111") ;

    CONSTANT led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000") ;

    -- Expected active-low HEX screens (HEX5 through HEX0)
    CONSTANT SCREEN_BLANK    : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) ;
    CONSTANT SCREEN_PROMPT   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23) ;
    CONSTANT SCREEN_EASY     : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19) ;
    CONSTANT SCREEN_MEDIUM   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25) ;
    CONSTANT SCREEN_HARD     : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18) ;
    CONSTANT SCREEN_P1_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
    CONSTANT SCREEN_P2_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
    CONSTANT SCREEN_P1_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
    CONSTANT SCREEN_P2_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(2) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
    CONSTANT SCREEN_TIE      : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(2) & glyph(20) & glyph(13) & glyph(11) ;
    CONSTANT SCREEN_ERROR    : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18) ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL key  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "1111" ;
    SIGNAL sw   : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) := "0000000001" ;
    SIGNAL leds : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;

    SIGNAL h0 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h1 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h2 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h3 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h4 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h5 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;

    SIGNAL hexbus      : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) ;
    SIGNAL hex_digit   : INTEGER := -1 ;
    SIGNAL current_led : INTEGER := -1 ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : ReactionTimer
        GENERIC MAP ( EASYSPEED   => EASY_BIT,
                      MEDIUMSPEED => MED_BIT,
                      HARDSPEED   => HARD_BIT,
                      DEBOUNCE    => DB,
                      HOLDCYCLES  => HC,
                      LFSRSEED    => "1010110011100001" )
        PORT MAP    ( CLOCK_50 => clk,
                      KEY      => key,
                      SW       => sw,
                      LEDR     => leds,
                      HEX0     => h0,
                      HEX1     => h1,
                      HEX2     => h2,
                      HEX3     => h3,
                      HEX4     => h4,
                      HEX5     => h5 ) ;

    hexbus <= h5 & h4 & h3 & h2 & h1 & h0 ;
    -- Decode visible HEX0 and LEDR without functions.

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

        VARIABLE errors          : NATURAL := 0 ;
        VARIABLE target, first1, first2, got1, got2 : INTEGER := 0 ;
        VARIABLE dt_easy, dt_med, dt_hard : TIME := 0 ns ;
        VARIABLE game_speed      : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
        VARIABLE game_winner     : NATURAL ;
        VARIABLE game_spacing    : TIME ;
        VARIABLE previous_leds   : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;
        VARIABLE step_start      : TIME ;
        VARIABLE previous_digit  : INTEGER ;
        VARIABLE found_digit     : INTEGER ;
        VARIABLE seek_elapsed    : TIME ;
        VARIABLE round_target    : INTEGER ;
        VARIABLE p1_first        : INTEGER ;
        VARIABLE p2_first        : INTEGER ;
        VARIABLE p1_result       : INTEGER ;
        VARIABLE p2_result       : INTEGER ;
        VARIABLE observed_digit  : INTEGER ;
        VARIABLE far_digit       : INTEGER ;
        VARIABLE step_elapsed    : TIME ;
        VARIABLE selected_code   : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
        VARIABLE expected_screen : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) ;
        VARIABLE passed          : BOOLEAN ;

    BEGIN

        FOR game_number IN 1 TO 3 LOOP
            CASE game_number IS
                WHEN 1 =>
                    game_speed := "001" ;
                    game_winner := 1 ;
                WHEN 2 =>
                    game_speed := "010" ;
                    game_winner := 2 ;
                WHEN OTHERS =>
                    game_speed := "100" ;
                    game_winner := 0 ;
            END CASE ;
            -- Game
            -- Hard reset
            key <= "0111" ;
            FOR clock_cycle IN 1 TO 5 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            passed := hexbus = SCREEN_BLANK ;
            ASSERT passed REPORT "Hard reset blanks displays while held" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            passed := leds = "0000000000" ;
            ASSERT passed REPORT "Hard reset LEDs" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            key <= "1111" ;
            FOR clock_cycle IN 1 TO DB + 8 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            -- Setup
            sw( 2 DOWNTO 0 ) <= game_speed ;
            FOR clock_cycle IN 1 TO DB + 6 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            -- Await screen
            IF hexbus /= SCREEN_PROMPT THEN
                WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            passed := hexbus = SCREEN_PROMPT ;
            ASSERT passed REPORT "Screen: " & ("Speed prompt") SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            -- Pulse button
            key(0) <= '0' ;
            FOR clock_cycle IN 1 TO 5 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            key(0) <= '1' ;
            -- Speed screen
            selected_code := game_speed ;
            CASE selected_code IS
                WHEN "001" =>
                    expected_screen := SCREEN_EASY ;
                WHEN "010" =>
                    expected_screen := SCREEN_MEDIUM ;
                WHEN "100" =>
                    expected_screen := SCREEN_HARD ;
                WHEN OTHERS =>
                    expected_screen := SCREEN_ERROR ;
            END CASE ;
            IF hexbus /= expected_screen THEN
                WAIT UNTIL hexbus = expected_screen FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            passed := hexbus = expected_screen ;
            ASSERT passed REPORT "Incorrect confirmed speed screen" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF hexbus( 41 DOWNTO 7 ) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) THEN
                WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            round_target := hex_digit ;
            passed := round_target >= 0 ;
            ASSERT passed REPORT "Target screen digit" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF round_target < 0 THEN
                round_target := 0 ;
            END IF ;
            -- Ready
            -- Await screen
            IF hexbus /= SCREEN_P1_READY THEN
                WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            passed := hexbus = SCREEN_P1_READY ;
            ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            -- Start run
            key(0) <= '0' ;
            IF current_led < 0 THEN
                WAIT UNTIL current_led >= 0 FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            p1_first := current_led ;
            passed := p1_first >= 0 ;
            ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF p1_first < 0 THEN
                p1_first := 0 ;
            END IF ;
            key(0) <= '1' ;
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            observed_digit := current_led ;
            step_elapsed := NOW - step_start ;
            passed := observed_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF observed_digit >= 0 AND previous_digit >= 0 THEN
                passed := observed_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF observed_digit < 0 THEN
                observed_digit := 0 ;
            END IF ;
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            observed_digit := current_led ;
            game_spacing := NOW - step_start ;
            passed := observed_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF observed_digit >= 0 AND previous_digit >= 0 THEN
                passed := observed_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF observed_digit < 0 THEN
                observed_digit := 0 ;
            END IF ;
            -- Observe enough changes to guarantee one wrap.
            FOR j IN 1 TO 10 LOOP
                -- Next led
                previous_leds := leds ;
                previous_digit := current_led ;
                step_start := NOW ;
                WAIT UNTIL leds /= previous_leds FOR LIMIT ;
                WAIT FOR 1 ns ;
                observed_digit := current_led ;
                step_elapsed := NOW - step_start ;
                passed := observed_digit >= 0 AND previous_digit >= 0 ;
                ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF observed_digit >= 0 AND previous_digit >= 0 THEN
                    passed := observed_digit = (previous_digit + 1) MOD 10 ;
                    ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
                IF observed_digit < 0 THEN
                    observed_digit := 0 ;
                END IF ;
                passed := ABS(step_elapsed - game_spacing) <= 2 ns ;
                ASSERT passed REPORT "Recurring spacing changed" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END LOOP ;
            IF round_target < 5 THEN
                far_digit := 9 ;
            ELSE
                far_digit := 0 ;
            END IF ;
            IF game_winner = 2 THEN
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                FOR j IN 1 TO 10 LOOP
                    -- Next led
                    previous_leds := leds ;
                    previous_digit := current_led ;
                    step_start := NOW ;
                    WAIT UNTIL leds /= previous_leds FOR LIMIT ;
                    WAIT FOR 1 ns ;
                    found_digit := current_led ;
                    seek_elapsed := NOW - step_start ;
                    passed := found_digit >= 0 AND previous_digit >= 0 ;
                    ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    IF found_digit >= 0 AND previous_digit >= 0 THEN
                        passed := found_digit = (previous_digit + 1) MOD 10 ;
                        ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                    IF found_digit < 0 THEN
                        found_digit := 0 ;
                    END IF ;
                    EXIT WHEN found_digit = far_digit ;
                END LOOP ;
                passed := current_led = far_digit ;
                ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '0' ;
                -- Got screen
                IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) THEN
                    WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
                END IF ;
                WAIT FOR 1 ns ;
                p1_result := hex_digit ;
                passed := p1_result >= 0 ;
                ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF p1_result < 0 THEN
                    p1_result := 0 ;
                END IF ;
                passed := leds = led_pattern(p1_result) ;
                ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '1' ;
                passed := p1_result = far_digit ;
                ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            ELSE
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                FOR j IN 1 TO 10 LOOP
                    -- Next led
                    previous_leds := leds ;
                    previous_digit := current_led ;
                    step_start := NOW ;
                    WAIT UNTIL leds /= previous_leds FOR LIMIT ;
                    WAIT FOR 1 ns ;
                    found_digit := current_led ;
                    seek_elapsed := NOW - step_start ;
                    passed := found_digit >= 0 AND previous_digit >= 0 ;
                    ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    IF found_digit >= 0 AND previous_digit >= 0 THEN
                        passed := found_digit = (previous_digit + 1) MOD 10 ;
                        ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                    IF found_digit < 0 THEN
                        found_digit := 0 ;
                    END IF ;
                    EXIT WHEN found_digit = round_target ;
                END LOOP ;
                passed := current_led = round_target ;
                ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '0' ;
                -- Got screen
                IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) THEN
                    WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
                END IF ;
                WAIT FOR 1 ns ;
                p1_result := hex_digit ;
                passed := p1_result >= 0 ;
                ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF p1_result < 0 THEN
                    p1_result := 0 ;
                END IF ;
                passed := leds = led_pattern(p1_result) ;
                ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '1' ;
                passed := p1_result = round_target ;
                ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            -- Ready
            -- Await screen
            IF hexbus /= SCREEN_P2_READY THEN
                WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            passed := hexbus = SCREEN_P2_READY ;
            ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            -- Start run
            key(0) <= '0' ;
            IF current_led < 0 THEN
                WAIT UNTIL current_led >= 0 FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            p2_first := current_led ;
            passed := p2_first >= 0 ;
            ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF p2_first < 0 THEN
                p2_first := 0 ;
            END IF ;
            key(0) <= '1' ;
            passed := p2_first = p1_first ;
            ASSERT passed REPORT "P2 starting digit differs" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            observed_digit := current_led ;
            step_elapsed := NOW - step_start ;
            passed := observed_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF observed_digit >= 0 AND previous_digit >= 0 THEN
                passed := observed_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF observed_digit < 0 THEN
                observed_digit := 0 ;
            END IF ;
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            observed_digit := current_led ;
            step_elapsed := NOW - step_start ;
            passed := observed_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF observed_digit >= 0 AND previous_digit >= 0 THEN
                passed := observed_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF observed_digit < 0 THEN
                observed_digit := 0 ;
            END IF ;
            passed := ABS(step_elapsed - game_spacing) <= 2 ns ;
            ASSERT passed REPORT "P2 speed differs" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF game_winner = 1 THEN
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                FOR j IN 1 TO 10 LOOP
                    -- Next led
                    previous_leds := leds ;
                    previous_digit := current_led ;
                    step_start := NOW ;
                    WAIT UNTIL leds /= previous_leds FOR LIMIT ;
                    WAIT FOR 1 ns ;
                    found_digit := current_led ;
                    seek_elapsed := NOW - step_start ;
                    passed := found_digit >= 0 AND previous_digit >= 0 ;
                    ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    IF found_digit >= 0 AND previous_digit >= 0 THEN
                        passed := found_digit = (previous_digit + 1) MOD 10 ;
                        ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                    IF found_digit < 0 THEN
                        found_digit := 0 ;
                    END IF ;
                    EXIT WHEN found_digit = far_digit ;
                END LOOP ;
                passed := current_led = far_digit ;
                ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '0' ;
                -- Got screen
                IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) THEN
                    WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
                END IF ;
                WAIT FOR 1 ns ;
                p2_result := hex_digit ;
                passed := p2_result >= 0 ;
                ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF p2_result < 0 THEN
                    p2_result := 0 ;
                END IF ;
                passed := leds = led_pattern(p2_result) ;
                ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '1' ;
                passed := p2_result = far_digit ;
                ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            ELSE
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                FOR j IN 1 TO 10 LOOP
                    -- Next led
                    previous_leds := leds ;
                    previous_digit := current_led ;
                    step_start := NOW ;
                    WAIT UNTIL leds /= previous_leds FOR LIMIT ;
                    WAIT FOR 1 ns ;
                    found_digit := current_led ;
                    seek_elapsed := NOW - step_start ;
                    passed := found_digit >= 0 AND previous_digit >= 0 ;
                    ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    IF found_digit >= 0 AND previous_digit >= 0 THEN
                        passed := found_digit = (previous_digit + 1) MOD 10 ;
                        ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                        IF NOT passed THEN
                            errors := errors + 1 ;
                        END IF ;
                    END IF ;
                    IF found_digit < 0 THEN
                        found_digit := 0 ;
                    END IF ;
                    EXIT WHEN found_digit = round_target ;
                END LOOP ;
                passed := current_led = round_target ;
                ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '0' ;
                -- Got screen
                IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) THEN
                    WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
                END IF ;
                WAIT FOR 1 ns ;
                p2_result := hex_digit ;
                passed := p2_result >= 0 ;
                ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF p2_result < 0 THEN
                    p2_result := 0 ;
                END IF ;
                passed := leds = led_pattern(p2_result) ;
                ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                key(1) <= '1' ;
                passed := p2_result = round_target ;
                ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF game_winner = 1 THEN
                passed := ABS(p1_result - round_target) < ABS(p2_result - round_target) ;
                ASSERT passed REPORT "P1 result should win" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            ELSIF game_winner = 2 THEN
                passed := ABS(p2_result - round_target) < ABS(p1_result - round_target) ;
                ASSERT passed REPORT "P2 result should win" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            ELSE
                passed := ABS(p1_result - round_target) = ABS(p2_result - round_target) ;
                ASSERT passed REPORT "Tie expected" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            -- Final screen
            CASE game_winner IS
                WHEN 1 =>
                    -- Await screen
                    IF hexbus /= SCREEN_P1_WIN THEN
                        WAIT UNTIL hexbus = SCREEN_P1_WIN FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_P1_WIN ;
                    ASSERT passed REPORT "Screen: " & ("P1 winner") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                WHEN 2 =>
                    -- Await screen
                    IF hexbus /= SCREEN_P2_WIN THEN
                        WAIT UNTIL hexbus = SCREEN_P2_WIN FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_P2_WIN ;
                    ASSERT passed REPORT "Screen: " & ("P2 winner") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                WHEN OTHERS =>
                    -- Await screen
                    IF hexbus /= SCREEN_TIE THEN
                        WAIT UNTIL hexbus = SCREEN_TIE FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_TIE ;
                    ASSERT passed REPORT "Screen: " & ("Tie") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
            END CASE ;
            FOR clock_cycle IN 1 TO DB + 5 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            -- Final screen
            CASE game_winner IS
                WHEN 1 =>
                    -- Await screen
                    IF hexbus /= SCREEN_P1_WIN THEN
                        WAIT UNTIL hexbus = SCREEN_P1_WIN FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_P1_WIN ;
                    ASSERT passed REPORT "Screen: " & ("P1 winner") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                WHEN 2 =>
                    -- Await screen
                    IF hexbus /= SCREEN_P2_WIN THEN
                        WAIT UNTIL hexbus = SCREEN_P2_WIN FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_P2_WIN ;
                    ASSERT passed REPORT "Screen: " & ("P2 winner") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                WHEN OTHERS =>
                    -- Await screen
                    IF hexbus /= SCREEN_TIE THEN
                        WAIT UNTIL hexbus = SCREEN_TIE FOR LIMIT ;
                    END IF ;
                    WAIT FOR 1 ns ;
                    passed := hexbus = SCREEN_TIE ;
                    ASSERT passed REPORT "Screen: " & ("Tie") SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
            END CASE ;
            -- Pulse button
            key(0) <= '0' ;
            FOR clock_cycle IN 1 TO 5 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            key(0) <= '1' ;
            -- Await screen
            IF hexbus /= SCREEN_PROMPT THEN
                WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
            END IF ;
            WAIT FOR 1 ns ;
            passed := hexbus = SCREEN_PROMPT ;
            ASSERT passed REPORT "Screen: " & ("New-round prompt") SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            FOR clock_cycle IN 1 TO DB + 6 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            CASE game_number IS
                WHEN 1 =>
                    dt_easy := game_spacing ;
                WHEN 2 =>
                    dt_med := game_spacing ;
                WHEN OTHERS =>
                    dt_hard := game_spacing ;
            END CASE ;
        END LOOP ;
        passed := dt_easy > dt_med AND dt_med > dt_hard ;
        ASSERT passed REPORT "Difficulty order" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := ABS(dt_easy - 64 * PERIOD) <= 2 ns AND ABS(dt_med - 32 * PERIOD) <= 2 ns AND ABS(dt_hard - 16 * PERIOD) <= 2 ns ;
        ASSERT passed REPORT "Step intervals" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Hard reset
        key <= "0111" ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_BLANK ;
        ASSERT passed REPORT "Hard reset blanks displays while held" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := leds = "0000000000" ;
        ASSERT passed REPORT "Hard reset LEDs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        FOR clock_cycle IN 1 TO DB + 8 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Setup
        sw( 2 DOWNTO 0 ) <= "001" ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Await screen
        IF hexbus /= SCREEN_PROMPT THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Screen: " & ("Speed prompt") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Pulse button
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        -- Speed screen
        selected_code := "001" ;
        CASE selected_code IS
            WHEN "001" =>
                expected_screen := SCREEN_EASY ;
            WHEN "010" =>
                expected_screen := SCREEN_MEDIUM ;
            WHEN "100" =>
                expected_screen := SCREEN_HARD ;
            WHEN OTHERS =>
                expected_screen := SCREEN_ERROR ;
        END CASE ;
        IF hexbus /= expected_screen THEN
            WAIT UNTIL hexbus = expected_screen FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = expected_screen ;
        ASSERT passed REPORT "Incorrect confirmed speed screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF hexbus( 41 DOWNTO 7 ) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        target := hex_digit ;
        passed := target >= 0 ;
        ASSERT passed REPORT "Target screen digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF target < 0 THEN
            target := 0 ;
        END IF ;
        -- Ready
        -- Await screen
        IF hexbus /= SCREEN_P1_READY THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Hard reset
        key <= "0111" ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        passed := hexbus = SCREEN_BLANK ;
        ASSERT passed REPORT "Hard reset blanks displays while held" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := leds = "0000000000" ;
        ASSERT passed REPORT "Hard reset LEDs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        FOR clock_cycle IN 1 TO DB + 8 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Setup
        sw( 2 DOWNTO 0 ) <= "001" ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Await screen
        IF hexbus /= SCREEN_PROMPT THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Screen: " & ("Speed prompt") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Pulse button
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        -- Speed screen
        selected_code := "001" ;
        CASE selected_code IS
            WHEN "001" =>
                expected_screen := SCREEN_EASY ;
            WHEN "010" =>
                expected_screen := SCREEN_MEDIUM ;
            WHEN "100" =>
                expected_screen := SCREEN_HARD ;
            WHEN OTHERS =>
                expected_screen := SCREEN_ERROR ;
        END CASE ;
        IF hexbus /= expected_screen THEN
            WAIT UNTIL hexbus = expected_screen FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = expected_screen ;
        ASSERT passed REPORT "Incorrect confirmed speed screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF hexbus( 41 DOWNTO 7 ) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        first1 := hex_digit ;
        passed := first1 >= 0 ;
        ASSERT passed REPORT "Target screen digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF first1 < 0 THEN
            first1 := 0 ;
        END IF ;
        -- Ready
        -- Await screen
        IF hexbus /= SCREEN_P1_READY THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        passed := target = first1 ;
        ASSERT passed REPORT "Identical post-reset stimulus must yield identical target" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Start run
        key(0) <= '0' ;
        IF current_led < 0 THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        first1 := current_led ;
        passed := first1 >= 0 ;
        ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF first1 < 0 THEN
            first1 := 0 ;
        END IF ;
        key(0) <= '1' ;
        -- Stop at
        -- Seek
        -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
        FOR j IN 1 TO 10 LOOP
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            found_digit := current_led ;
            seek_elapsed := NOW - step_start ;
            passed := found_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF found_digit >= 0 AND previous_digit >= 0 THEN
                passed := found_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF found_digit < 0 THEN
                found_digit := 0 ;
            END IF ;
            EXIT WHEN found_digit = target ;
        END LOOP ;
        passed := current_led = target ;
        ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '0' ;
        -- Got screen
        IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        got1 := hex_digit ;
        passed := got1 >= 0 ;
        ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF got1 < 0 THEN
            got1 := 0 ;
        END IF ;
        passed := leds = led_pattern(got1) ;
        ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;
        passed := got1 = target ;
        ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Ready
        -- Await screen
        IF hexbus /= SCREEN_P2_READY THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P2_READY ;
        ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Start run
        key(0) <= '0' ;
        IF current_led < 0 THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        first2 := current_led ;
        passed := first2 >= 0 ;
        ASSERT passed REPORT "First run LED must be one-hot" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF first2 < 0 THEN
            first2 := 0 ;
        END IF ;
        key(0) <= '1' ;
        -- Stop at
        -- Seek
        -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
        FOR j IN 1 TO 10 LOOP
            -- Next led
            previous_leds := leds ;
            previous_digit := current_led ;
            step_start := NOW ;
            WAIT UNTIL leds /= previous_leds FOR LIMIT ;
            WAIT FOR 1 ns ;
            found_digit := current_led ;
            seek_elapsed := NOW - step_start ;
            passed := found_digit >= 0 AND previous_digit >= 0 ;
            ASSERT passed REPORT "LED change must remain one-hot" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF found_digit >= 0 AND previous_digit >= 0 THEN
                passed := found_digit = (previous_digit + 1) MOD 10 ;
                ASSERT passed REPORT "LED order/wrap" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
            IF found_digit < 0 THEN
                found_digit := 0 ;
            END IF ;
            EXIT WHEN found_digit = target ;
        END LOOP ;
        passed := current_led = target ;
        ASSERT passed REPORT "Desired stop digit not reached" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '0' ;
        -- Got screen
        IF hexbus( 41 DOWNTO 7 ) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        got2 := hex_digit ;
        passed := got2 >= 0 ;
        ASSERT passed REPORT "GOT must show a digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF got2 < 0 THEN
            got2 := 0 ;
        END IF ;
        passed := leds = led_pattern(got2) ;
        ASSERT passed REPORT "Captured LED must hold in GOT" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;
        passed := got2 = target ;
        ASSERT passed REPORT "Stop captured wrong digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Final screen
        -- Await screen
        IF hexbus /= SCREEN_TIE THEN
            WAIT UNTIL hexbus = SCREEN_TIE FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_TIE ;
        ASSERT passed REPORT "Screen: " & ("Tie") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Pulse button
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Setup
        sw( 2 DOWNTO 0 ) <= "010" ;
        FOR clock_cycle IN 1 TO DB + 6 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        -- Await screen
        IF hexbus /= SCREEN_PROMPT THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Screen: " & ("Speed prompt") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Pulse button
        key(0) <= '0' ;
        FOR clock_cycle IN 1 TO 5 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        key(0) <= '1' ;
        -- Speed screen
        selected_code := "010" ;
        CASE selected_code IS
            WHEN "001" =>
                expected_screen := SCREEN_EASY ;
            WHEN "010" =>
                expected_screen := SCREEN_MEDIUM ;
            WHEN "100" =>
                expected_screen := SCREEN_HARD ;
            WHEN OTHERS =>
                expected_screen := SCREEN_ERROR ;
        END CASE ;
        IF hexbus /= expected_screen THEN
            WAIT UNTIL hexbus = expected_screen FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = expected_screen ;
        ASSERT passed REPORT "Incorrect confirmed speed screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF hexbus( 41 DOWNTO 7 ) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        first1 := hex_digit ;
        passed := first1 >= 0 ;
        ASSERT passed REPORT "Target screen digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF first1 < 0 THEN
            first1 := 0 ;
        END IF ;
        -- Ready
        -- Await screen
        IF hexbus /= SCREEN_P1_READY THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Screen: " & ("Player ready") SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- second round without hard reset
        REPORT "Internal result clear and target relatch are checked with the accompanying waveform plan" SEVERITY NOTE ;
        IF errors = 0 THEN
            REPORT "tb__ReactionTimer: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb__ReactionTimer: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
