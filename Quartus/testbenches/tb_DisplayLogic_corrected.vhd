LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_DisplayLogic IS
END tb_DisplayLogic ;

ARCHITECTURE test OF tb_DisplayLogic IS

    COMPONENT DisplayLogic IS
        PORT    ( clk          : IN  STD_LOGIC ;
                  reset        : IN  STD_LOGIC ;
                  activeplayer : IN  STD_LOGIC ;
                  speed        : IN  STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
                  target       : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P1win        : IN  STD_LOGIC ;
                  P2win        : IN  STD_LOGIC ;
                  tie          : IN  STD_LOGIC ;
                  P1capture    : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P2capture    : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  statecode    : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  sequence     : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P1valid      : IN  STD_LOGIC ;
                  P2valid      : IN  STD_LOGIC ;
                  P1score      : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  P2score      : IN  STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  invalidspeed : IN  STD_LOGIC ;
                  speedreject  : IN  STD_LOGIC ;
                  disp0        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  disp1        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  disp2        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  disp3        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  disp4        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  disp5        : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
                  ledrsig      : OUT STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ) ;
    END COMPONENT ;

    -- Types
    TYPE glyph_table IS ARRAY( 0 TO 31 ) OF STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    TYPE binary4_table IS ARRAY ( 0 TO 15 ) OF STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
    TYPE led_table IS ARRAY ( 0 TO 9 ) OF STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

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

    CONSTANT binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111") ;

    CONSTANT led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000") ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset   : STD_LOGIC := '1' ;
    SIGNAL player  : STD_LOGIC := '0' ;
    SIGNAL w1      : STD_LOGIC := '0' ;
    SIGNAL w2      : STD_LOGIC := '0' ;
    SIGNAL tie     : STD_LOGIC := '0' ;
    SIGNAL v1      : STD_LOGIC := '0' ;
    SIGNAL v2      : STD_LOGIC := '0' ;
    SIGNAL invalid : STD_LOGIC := '0' ;
    SIGNAL rejectsig : STD_LOGIC := '0' ;
    SIGNAL speed   : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) := "001" ;
    SIGNAL target  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL p1      : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL p2      : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL code    : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL digit   : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL score1  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;
    SIGNAL score2  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) := "0000" ;

    SIGNAL h0 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h1 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h2 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h3 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h4 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    SIGNAL h5 : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;

    SIGNAL leds : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;

    SIGNAL hexbus : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : DisplayLogic
        PORT MAP    ( clk          => clk,
                      reset        => reset,
                      activeplayer => player,
                      speed        => speed,
                      target       => target,
                      P1win        => w1,
                      P2win        => w2,
                      tie          => tie,
                      P1capture    => p1,
                      P2capture    => p2,
                      statecode    => code,
                      sequence     => digit,
                      P1valid      => v1,
                      P2valid      => v2,
                      P1score      => score1,
                      P2score      => score2,
                      invalidspeed => invalid,
                      speedreject  => rejectsig,
                      disp0        => h0,
                      disp1        => h1,
                      disp2        => h2,
                      disp3        => h3,
                      disp4        => h4,
                      disp5        => h5,
                      ledrsig      => leds ) ;

    hexbus <= h5 & h4 & h3 & h2 & h1 & h0 ;

    stimulus : PROCESS

        VARIABLE errors       : NATURAL := 0 ;
        VARIABLE expected_hex : STD_LOGIC_VECTOR( 41 DOWNTO 0 ) ;
        VARIABLE saved_leds   : STD_LOGIC_VECTOR( 9 DOWNTO 0 ) ;
        VARIABLE passed       : BOOLEAN ;

    BEGIN

        -- Test fixed screens and the variable target/result positions.
        -- glyph indexes use the SegDecoder code table above.
        FOR screen IN 0 TO 20 LOOP
            CASE screen IS
                WHEN 0 =>
                    -- Hard reset
                    reset <= '1' ;
                    expected_hex := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) ;
                WHEN 1 =>
                    -- Speed prompt
                    reset <= '0' ;
                    code <= "0000" ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23) ;
                WHEN 2 | 3 =>
                    -- Reject and persistent error
                    invalid <= '1' ;
                    IF screen = 2 THEN
                        rejectsig <= '1' ;
                    ELSE
                        rejectsig <= '0' ;
                    END IF ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18) ;
                WHEN 4 =>
                    -- Error clears
                    invalid <= '0' ;
                    rejectsig <= '0' ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23) ;
                WHEN 5 =>
                    -- Easy
                    code <= "0001" ;
                    speed <= "001" ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19) ;
                WHEN 6 =>
                    -- Medium
                    speed <= "010" ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25) ;
                WHEN 7 =>
                    -- Hard
                    speed <= "100" ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18) ;
                WHEN 8 =>
                    -- Invalid confirmed speed should indicate error
                    speed <= "000" ;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18) ;
                WHEN 9 =>
                    -- Target 6
                    speed <= "100" ;
                    code <= "0011" ;
                    target <= "0110" ;
                    expected_hex := glyph(20) & glyph(10) & glyph(18) & glyph(12) & glyph(24) & glyph(6) ;
                WHEN 10 =>
                    -- P1 ready
                    code <= "0010" ;
                    player <= '0' ;
                    expected_hex := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
                WHEN 11 =>
                    -- P1 running
                    code <= "0110" ;
                    expected_hex := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
                WHEN 12 | 13 =>
                    -- P1 result / invalid result
                    code <= "0111" ;
                    p1 <= "1001" ;
                    IF screen = 12 THEN
                        v1 <= '1' ;
                        expected_hex := glyph(17) & glyph(1) & glyph(12) & glyph(16) & glyph(20) & glyph(9) ;
                    ELSE
                        v1 <= '0' ;
                        expected_hex := glyph(17) & glyph(1) & glyph(12) & glyph(16) & glyph(20) & glyph(23) ;
                    END IF ;
                WHEN 14 =>
                    -- P2 ready
                    code <= "0101" ;
                    player <= '1' ;
                    expected_hex := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
                WHEN 15 =>
                    -- P2 run
                    code <= "0100" ;
                    digit <= "0011" ;
                    expected_hex := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22) ;
                WHEN 16 | 17 =>
                    -- P2 result / invalid result
                    code <= "1100" ;
                    p2 <= "0011" ;
                    IF screen = 16 THEN
                        v2 <= '1' ;
                        expected_hex := glyph(17) & glyph(2) & glyph(12) & glyph(16) & glyph(20) & glyph(3) ;
                    ELSE
                        v2 <= '0' ;
                        expected_hex := glyph(17) & glyph(2) & glyph(12) & glyph(16) & glyph(20) & glyph(23) ;
                    END IF ;
                WHEN 18 =>
                    -- P1 winner (target 6, P1 error 0, P2 error 3)
                    code <= "1101" ;
                    v1 <= '1' ;
                    v2 <= '1' ;
                    p1 <= "0110" ;
                    p2 <= "0011" ;
                    score1 <= "0000" ;
                    score2 <= "0011" ;
                    w1 <= '1' ;
                    w2 <= '0' ;
                    tie <= '0' ;
                    expected_hex := glyph(17) & glyph(1) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
                WHEN 19 =>
                    -- P2 winner (P1 error 3, P2 error 0)
                    p1 <= "1001" ;
                    p2 <= "0110" ;
                    score1 <= "0011" ;
                    score2 <= "0000" ;
                    w1 <= '0' ;
                    w2 <= '1' ;
                    expected_hex := glyph(17) & glyph(2) & glyph(14) & glyph(21) & glyph(13) & glyph(15) ;
                WHEN OTHERS =>
                    -- Tie (both errors 3)
                    p2 <= "0011" ;
                    score2 <= "0011" ;
                    w2 <= '0' ;
                    tie <= '1' ;
                    expected_hex := glyph(17) & glyph(1) & glyph(2) & glyph(20) & glyph(13) & glyph(11) ;
            END CASE ;

            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := hexbus = expected_hex ;
            ASSERT passed REPORT "HEX5..HEX0 mismatch, screen " & INTEGER'IMAGE(screen) SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;

            -- Test the 10 LEDs during P1 RUN.
            IF screen = 11 THEN
                FOR d IN 0 TO 9 LOOP
                    digit <= binary4(d) ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    passed := leds = led_pattern(d) ;
                    ASSERT passed REPORT "Incorrect one-hot sequence LED" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END LOOP ;
            END IF ;
            CASE screen IS
                WHEN 0 | 4 =>
                    passed := leds = "0000000000" ;
                WHEN 2 | 3 | 18 | 19 | 20 =>
                    passed := leds /= "0000000000" ;
                WHEN 12 =>
                    passed := leds = "1000000000" ;
                WHEN 15 | 16 =>
                    passed := leds = "0000001000" ;
                WHEN OTHERS =>
                    passed := TRUE ;
            END CASE ;
            ASSERT passed REPORT "LED indication incorrect, screen " & INTEGER'IMAGE(screen) SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF screen = 18 OR screen = 19 OR screen = 20 THEN
                saved_leds := leds ;
                FOR cycle IN 1 TO 3 LOOP
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    passed := leds = saved_leds AND hexbus = expected_hex ;
                    ASSERT passed REPORT "Winner/tie display did not hold" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END LOOP ;
            END IF ;
        END LOOP ;
        code <= "0000" ;
        player <= '0' ;
        w1 <= '0' ;
        w2 <= '0' ;
        tie <= '0' ;
        v1 <= '0' ;
        v2 <= '0' ;
        p1 <= "0000" ;
        p2 <= "0000" ;
        score1 <= "0000" ;
        score2 <= "0000" ;
        expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23) ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := leds = "0000000000" AND hexbus = expected_hex ;
        ASSERT passed REPORT "Leaving comparison must clear winner indication" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_DisplayLogic: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_DisplayLogic: FAIL" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
