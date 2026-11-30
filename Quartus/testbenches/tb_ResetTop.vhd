-- File: tb_ResetTop.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test ReactionTimer functionality
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_ResetTop IS
END tb_ResetTop ;

ARCHITECTURE test OF tb_ResetTop IS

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

    TYPE glyph_table IS ARRAY( 0 TO 31 ) OF STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;

    CONSTANT PERIOD   : TIME := 20 ns ;
    CONSTANT EASY_BIT : POSITIVE := 5 ;
    CONSTANT MED_BIT  : POSITIVE := 4 ;
    CONSTANT HARD_BIT : POSITIVE := 3 ;
    CONSTANT DB       : POSITIVE := 4 ;
    CONSTANT HC       : POSITIVE := 24 ;
    CONSTANT LIMIT    : TIME := (HC + 12) * PERIOD + 2 ** (EASY_BIT + 1) * PERIOD * 12 ;

-- individual HEX displays
    CONSTANT glyph : glyph_table := (
        "1000000", "1111001", "0100100", "0110000",
        "0011001", "0010010", "0000010", "1111000",
        "0000000", "0011000", "0001000", "0000110",
        "0010000", "1111001", "1000111", "1001000",
        "0011100", "0001100", "0101111", "0010010",
        "1001110", "1000001", "0011001", "0111111",
        "0110111", "0100001", "0001001", "1111111",
        "1111111", "1111111", "1111111", "1111111") ;

-- HEX "screen" displays
    CONSTANT SCREEN_BLANK    : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) ;
    CONSTANT SCREEN_PROMPT   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23) ;
    CONSTANT SCREEN_EASY     : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19) ;
    CONSTANT SCREEN_P1_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
    CONSTANT SCREEN_P2_READY : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
    CONSTANT SCREEN_P1_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
    CONSTANT SCREEN_P2_WIN   : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(2) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
    CONSTANT SCREEN_TIE      : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(2) & glyph(20) & glyph(13) & glyph(11) ;

    CONSTANT P1_GOT : STD_LOGIC_VECTOR( 34 DOWNTO 0 ) := glyph(17) & glyph(1) & glyph(12) & glyph(16) & glyph(20) ;
    CONSTANT P2_GOT : STD_LOGIC_VECTOR( 34 DOWNTO 0 ) := glyph(17) & glyph(2) & glyph(12) & glyph(16) & glyph(20) ;
    CONSTANT BUTTON_TIME : TIME := (DB + 4) * PERIOD ;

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

    DUT : ReactionTimer GENERIC MAP ( EASYSPEED   => EASY_BIT,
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

        VARIABLE errors       : NATURAL := 0 ;
        VARIABLE passed       : BOOLEAN ;
        VARIABLE first_digit  : INTEGER := -1 ;
        VARIABLE final_screen : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) ;

    BEGIN

-- test 1: hard reset
    -- KEY(3) is pressed, all LEDR should be off and HEX display should be blank
        key <= "0111" ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_BLANK AND leds = "0000000000" ;
        ASSERT passed REPORT "Startup hard reset blanks HEX and LEDs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- KEY(3) is released, HEX display should be on SPEEDSELECT
        key <= "1111" ;
        WAIT FOR BUTTON_TIME ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Startup hard reset returns to speed selection" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 2: soft reset ignored
    -- if KEY(2) is pressed before P1READY, it is ignored
    -- screen should remain on SPEEDSELECT
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Soft reset ignored in setup" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 3: hard reset mid-game
    -- if KEY(3) is pressed in the middle of P1PLAY, everything is clered and screen should return to SPEEDSELECT
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_EASY) THEN
            WAIT UNTIL hexbus = SCREEN_EASY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_EASY ;
        ASSERT passed REPORT "Easy speed confirmed" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Player 1 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 ;
        ASSERT passed REPORT "Player 1 running" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        key <= "0111" ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_BLANK AND leds = "0000000000" ;
        ASSERT passed REPORT "Hard reset during run blanks HEX and LEDs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        WAIT FOR BUTTON_TIME ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Hard reset during run returns to speed selection" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 4: soft reset during turn
    
    
        key(0) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '1' ;
        IF NOT (hexbus = SCREEN_EASY) THEN
            WAIT UNTIL hexbus = SCREEN_EASY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_EASY ;
        ASSERT passed REPORT "Easy speed confirmed" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Player 1 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 ;
        ASSERT passed REPORT "Player 1 running" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        first_digit := current_led ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        IF NOT (current_led >= 0 AND current_led /= first_digit) THEN
            WAIT UNTIL current_led >= 0 AND current_led /= first_digit FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led /= first_digit ;
        ASSERT passed REPORT "Player 1 counter advances before clear" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ; 
    -- 4a: if KEY(2) pressed during P1PLAY state, should go back to P1READY state, and restart turn   
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Player 1 clear during run returns to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Player 1 restarts at original digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = P1_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = P1_GOT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus( 41 DOWNTO 7 ) = P1_GOT AND hex_digit >= 0 AND current_led = hex_digit ;
        ASSERT passed REPORT "Player 1 result shows captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;
    -- 4b: if KEY(2) pressed during P1RESULT state, should go back to P1READY state, and retart turn 
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        IF NOT (hexbus = SCREEN_P1_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P1_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_READY ;
        ASSERT passed REPORT "Player 1 clear during result returns to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Player 1 result retry uses original digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = P1_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = P1_GOT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus( 41 DOWNTO 7 ) = P1_GOT AND hex_digit >= 0 AND current_led = hex_digit ;
        ASSERT passed REPORT "Player 1 result shows captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;


-- test 5: soft reset during P2's turn
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P2_READY ;
        ASSERT passed REPORT "Player 2 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Player 2 uses same starting digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        IF NOT (current_led >= 0 AND current_led /= first_digit) THEN
            WAIT UNTIL current_led >= 0 AND current_led /= first_digit FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led /= first_digit ;
        ASSERT passed REPORT "Player 2 counter advances before clear" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
     -- 5a: if KEY(2) pressed during P2PLAY state, should go back to P2READY state, and restart turn     
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P2_READY ;
        ASSERT passed REPORT "Player 2 clear during run returns to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Player 2 restarts at original digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = P2_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = P2_GOT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus( 41 DOWNTO 7 ) = P2_GOT AND hex_digit >= 0 AND current_led = hex_digit ;
        ASSERT passed REPORT "Player 2 result shows captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;
     -- 5b: if KEY(2) pressed during P2RESULT state, should go back to P2READY state, and retart turn 
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        IF NOT (hexbus = SCREEN_P2_READY) THEN
            WAIT UNTIL hexbus = SCREEN_P2_READY FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P2_READY ;
        ASSERT passed REPORT "Player 2 clear during result returns to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT FOR BUTTON_TIME ;
        key(0) <= '0' ;
        IF NOT (current_led >= 0) THEN
            WAIT UNTIL current_led >= 0 FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := current_led >= 0 AND current_led = first_digit ;
        ASSERT passed REPORT "Player 2 result retry uses original digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(0) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        key(1) <= '0' ;
        IF NOT (hexbus( 41 DOWNTO 7 ) = P2_GOT) THEN
            WAIT UNTIL hexbus( 41 DOWNTO 7 ) = P2_GOT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus( 41 DOWNTO 7 ) = P2_GOT AND hex_digit >= 0 AND current_led = hex_digit ;
        ASSERT passed REPORT "Player 2 result shows captured digit" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key(1) <= '1' ;

-- test 6: soft reset ignored after turns, during COMPARE
    -- if KEY(2) is pressed, display remains on the final COMPARE screen
        IF NOT (hexbus = SCREEN_P1_WIN OR hexbus = SCREEN_P2_WIN OR hexbus = SCREEN_TIE) THEN
            WAIT UNTIL hexbus = SCREEN_P1_WIN OR hexbus = SCREEN_P2_WIN OR hexbus = SCREEN_TIE FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_P1_WIN OR hexbus = SCREEN_P2_WIN OR hexbus = SCREEN_TIE ;
        ASSERT passed REPORT "Final comparison screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        final_screen := hexbus ;
        key(2) <= '0' ;
        WAIT FOR BUTTON_TIME ;
        key(2) <= '1' ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = final_screen ;
        ASSERT passed REPORT "Soft reset ignored on final screen" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
            
-- test 7: hard reset during COMPARE
    -- if KEY(3) is pressed, display goes blank
    -- when KEy(3) released, display goes back to SPEEDSELECT
        key <= "0111" ;
        WAIT FOR BUTTON_TIME ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_BLANK AND leds = "0000000000" ;
        ASSERT passed REPORT "Final hard reset blanks HEX and LEDs" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        key <= "1111" ;
        WAIT FOR BUTTON_TIME ;
        IF NOT (hexbus = SCREEN_PROMPT) THEN
            WAIT UNTIL hexbus = SCREEN_PROMPT FOR LIMIT ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := hexbus = SCREEN_PROMPT ;
        ASSERT passed REPORT "Final hard reset returns to speed selection" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        IF errors = 0 THEN
            REPORT "tb_ResetTop: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_ResetTop: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
            
END test ;
