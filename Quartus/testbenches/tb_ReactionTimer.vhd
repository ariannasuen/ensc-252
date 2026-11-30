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

    -- Constants
    CONSTANT PERIOD   : TIME := 20 ns ;
    CONSTANT EASY_BIT : POSITIVE := 5 ;
    CONSTANT MED_BIT  : POSITIVE := 4 ;
    CONSTANT HARD_BIT : POSITIVE := 3 ;
    CONSTANT DB       : POSITIVE := 4 ;
    CONSTANT HC       : POSITIVE := 24 ;
    CONSTANT LIMIT    : TIME := (HC + 12) * PERIOD + 2 ** (EASY_BIT + 1) * PERIOD * 12 ;

    CONSTANT BUTTON_TIME : TIME := 5 * PERIOD ;
    CONSTANT STABLE_TIME : TIME := (DB + 8) * PERIOD ;

    -- Expected active-low HEX screens (HEX5 through HEX0)
    CONSTANT SCREEN_BLANK    : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "1111111" & "1111111" & "1111111" & "1111111" & "1111111" & "1111111" ;
    CONSTANT SCREEN_PROMPT   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0010010" & "0001100" & "0110111" & "0111111" & "0111111" & "0111111" ;
    CONSTANT SCREEN_EASY     : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0010010" & "0001100" & "0110111" & "0000110" & "0001000" & "0010010" ;
    CONSTANT SCREEN_MEDIUM   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0010010" & "0001100" & "0110111" & "1001000" & "0000110" & "0100001" ;
    CONSTANT SCREEN_HARD     : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0010010" & "0001100" & "0110111" & "0001001" & "0001000" & "0101111" ;
    CONSTANT SCREEN_P1_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0001100" & "1111001" & "0001100" & "1000111" & "0001000" & "0011001" ;
    CONSTANT SCREEN_P2_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0001100" & "0100100" & "0001100" & "1000111" & "0001000" & "0011001" ;
    CONSTANT SCREEN_P1_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0001100" & "1111001" & "1000111" & "1000001" & "1111001" & "1001000" ;
    CONSTANT SCREEN_P2_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0001100" & "0100100" & "1000111" & "1000001" & "1111001" & "1001000" ;
    CONSTANT SCREEN_TIE      : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := "0001100" & "1111001" & "0100100" & "1001110" & "1111001" & "0000110" ;

    CONSTANT SCREEN_TARGET : STD_LOGIC_VECTOR( 34 DOWNTO 0 ) := "1001110" & "0001000" & "0101111" & "0010000" & "0110111" ;

    CONSTANT SCREEN_P1_GOT : STD_LOGIC_VECTOR( 34 DOWNTO 0 ) := "0001100" & "1111001" & "0010000" & "0011100" & "1001110" ;

    CONSTANT SCREEN_P2_GOT : STD_LOGIC_VECTOR( 34 DOWNTO 0 ) := "0001100" & "0100100" & "0010000" & "0011100" & "1001110" ;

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

        VARIABLE round_target, far_digit, first_digit : INTEGER ;
        VARIABLE p1_result, p2_result, previous_digit : INTEGER ;
        VARIABLE previous_leds : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;
        VARIABLE step_start, dt_easy, dt_med, dt_hard : TIME ;

    BEGIN

        -- Test 1: hard reset at startup
        key <= "0111" ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_BLANK AND leds = "0000000000" REPORT "Hard reset must blank displays and LEDs" SEVERITY FAILURE ;
        key <= "1111" ;
        WAIT FOR STABLE_TIME ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Reset must return to speed selection" SEVERITY FAILURE ;

        -- Test 2: easy game, P1 result
        sw( 2 DOWNTO 0 ) <= "001" ;
        WAIT FOR STABLE_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Speed selection prompt missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_EASY) THEN
            WAIT UNTIL hexbus = SCREEN_EASY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_EASY REPORT "EASY speed screen missing" SEVERITY FAILURE ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET REPORT "Target screen missing" SEVERITY FAILURE ;
        ASSERT hex_digit >= 0 REPORT "Target must be a decimal digit" SEVERITY FAILURE ;
        round_target := hex_digit ;
        IF round_target < 5 THEN
            far_digit := 9 ;
        ELSE
            far_digit := 0 ;
        END IF ;

        -- Player 1 turn
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P1_READY REPORT "Player 1 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 1 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        first_digit := current_led ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        dt_easy := NOW - step_start ;
        ASSERT ABS(dt_easy - 64 * PERIOD) <= 2 ns REPORT "Incorrect LED step interval" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = round_target FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = round_target REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT REPORT "Player 1 result screen missing" SEVERITY FAILURE ;
        p1_result := hex_digit ;
        ASSERT p1_result = round_target AND current_led = p1_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;

        -- Player 2 turn
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P2_READY REPORT "Player 2 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 2 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        ASSERT current_led = first_digit REPORT "Players must use the same starting digit" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        ASSERT ABS((NOW - step_start) - dt_easy) <= 2 ns REPORT "Player 2 must use the same speed" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = far_digit FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = far_digit REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT REPORT "Player 2 result screen missing" SEVERITY FAILURE ;
        p2_result := hex_digit ;
        ASSERT p2_result = far_digit AND current_led = p2_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;
        IF NOT (hexbus = SCREEN_P1_WIN) THEN
            WAIT UNTIL hexbus = SCREEN_P1_WIN FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P1_WIN REPORT "Incorrect final result" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;
        ASSERT hexbus = SCREEN_P1_WIN REPORT "Final screen must remain unchanged" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Confirm must start a new round" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;

        -- Test 3: medium game, P2 result
        sw( 2 DOWNTO 0 ) <= "010" ;
        WAIT FOR STABLE_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Speed selection prompt missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_MEDIUM) THEN
            WAIT UNTIL hexbus = SCREEN_MEDIUM FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_MEDIUM REPORT "MEDIUM speed screen missing" SEVERITY FAILURE ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET REPORT "Target screen missing" SEVERITY FAILURE ;
        ASSERT hex_digit >= 0 REPORT "Target must be a decimal digit" SEVERITY FAILURE ;
        round_target := hex_digit ;
        IF round_target < 5 THEN
            far_digit := 9 ;
        ELSE
            far_digit := 0 ;
        END IF ;

        -- Player 1 turn
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P1_READY REPORT "Player 1 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 1 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        first_digit := current_led ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        dt_med := NOW - step_start ;
        ASSERT ABS(dt_med - 32 * PERIOD) <= 2 ns REPORT "Incorrect LED step interval" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = far_digit FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = far_digit REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT REPORT "Player 1 result screen missing" SEVERITY FAILURE ;
        p1_result := hex_digit ;
        ASSERT p1_result = far_digit AND current_led = p1_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;

        -- Player 2 turn
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P2_READY REPORT "Player 2 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 2 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        ASSERT current_led = first_digit REPORT "Players must use the same starting digit" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        ASSERT ABS((NOW - step_start) - dt_med) <= 2 ns REPORT "Player 2 must use the same speed" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = round_target FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = round_target REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT REPORT "Player 2 result screen missing" SEVERITY FAILURE ;
        p2_result := hex_digit ;
        ASSERT p2_result = round_target AND current_led = p2_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;
        IF NOT (hexbus = SCREEN_P2_WIN) THEN
            WAIT UNTIL hexbus = SCREEN_P2_WIN FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P2_WIN REPORT "Incorrect final result" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;
        ASSERT hexbus = SCREEN_P2_WIN REPORT "Final screen must remain unchanged" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Confirm must start a new round" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;

        -- Test 4: hard game, TIE result
        sw( 2 DOWNTO 0 ) <= "100" ;
        WAIT FOR STABLE_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Speed selection prompt missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_HARD) THEN
            WAIT UNTIL hexbus = SCREEN_HARD FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_HARD REPORT "HARD speed screen missing" SEVERITY FAILURE ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_TARGET REPORT "Target screen missing" SEVERITY FAILURE ;
        ASSERT hex_digit >= 0 REPORT "Target must be a decimal digit" SEVERITY FAILURE ;
        round_target := hex_digit ;
        IF round_target < 5 THEN
            far_digit := 9 ;
        ELSE
            far_digit := 0 ;
        END IF ;

        -- Player 1 turn
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P1_READY REPORT "Player 1 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 1 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        first_digit := current_led ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        dt_hard := NOW - step_start ;
        ASSERT ABS(dt_hard - 16 * PERIOD) <= 2 ns REPORT "Incorrect LED step interval" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = round_target FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = round_target REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P1_GOT REPORT "Player 1 result screen missing" SEVERITY FAILURE ;
        p1_result := hex_digit ;
        ASSERT p1_result = round_target AND current_led = p1_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;

        -- Player 2 turn
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_P2_READY REPORT "Player 2 ready screen missing" SEVERITY FAILURE ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 REPORT "Player 2 must start with one LED" SEVERITY FAILURE ;
        key(0) <= '1' ;
        ASSERT current_led = first_digit REPORT "Players must use the same starting digit" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        previous_leds := leds ;
        previous_digit := current_led ;
        step_start := NOW ;
        WAIT UNTIL leds /= previous_leds FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led >= 0 AND current_led = (previous_digit + 1) MOD 10 REPORT "LED sequence must increment or wrap" SEVERITY FAILURE ;
        ASSERT ABS((NOW - step_start) - dt_hard) <= 2 ns REPORT "Player 2 must use the same speed" SEVERITY FAILURE ;

        -- Wait for a fresh transition to the desired digit
        WAIT UNTIL current_led = round_target FOR LIMIT ;
        WAIT FOR 1 ns ;
        ASSERT current_led = round_target REPORT "Desired stop digit not reached" SEVERITY FAILURE ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus( 41 DOWNTO 7 ) = SCREEN_P2_GOT REPORT "Player 2 result screen missing" SEVERITY FAILURE ;
        p2_result := hex_digit ;
        ASSERT p2_result = round_target AND current_led = p2_result REPORT "Captured digit must match desired LED" SEVERITY FAILURE ;
        key(1) <= '1' ;
        IF NOT (hexbus = SCREEN_TIE) THEN
            WAIT UNTIL hexbus = SCREEN_TIE FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_TIE REPORT "Incorrect final result" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;
        ASSERT hexbus = SCREEN_TIE REPORT "Final screen must remain unchanged" SEVERITY FAILURE ;
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Confirm must start a new round" SEVERITY FAILURE ;
        WAIT FOR STABLE_TIME ;

        -- Test 5: difficulty order
        ASSERT dt_easy > dt_med AND dt_med > dt_hard REPORT "Difficulty timing order incorrect" SEVERITY FAILURE ;

        -- Test 6: final hard reset
        key <= "0111" ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_BLANK AND leds = "0000000000" REPORT "Hard reset must blank displays and LEDs" SEVERITY FAILURE ;
        key <= "1111" ;
        WAIT FOR STABLE_TIME ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT FOR 1 ns ;
        ASSERT hexbus = SCREEN_PROMPT REPORT "Reset must return to speed selection" SEVERITY FAILURE ;

        REPORT "tb_ReactionTimer: PASS" SEVERITY NOTE ;
        finished <= TRUE ;
        WAIT ;

    END PROCESS ;
END test ;
