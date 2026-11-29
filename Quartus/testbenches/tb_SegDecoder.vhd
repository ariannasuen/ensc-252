LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_SegDecoder IS
END tb_SegDecoder ;

ARCHITECTURE test OF tb_SegDecoder IS

    COMPONENT SegDecoder IS
        PORT    ( D : IN  STD_LOGIC_VECTOR ( 4 DOWNTO 0 ) ;
                  Y : OUT STD_LOGIC_VECTOR ( 6 DOWNTO 0 ) ) ;
    END COMPONENT ;

    -- Types
    TYPE glyph_table IS ARRAY( 0 TO 31 ) OF STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;
    TYPE binary5_table IS ARRAY ( 0 TO 31 ) OF STD_LOGIC_VECTOR( 4 DOWNTO 0 ) ;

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

    CONSTANT binary5 : binary5_table := (
        "00000", "00001", "00010", "00011", "00100", "00101", "00110", "00111",
        "01000", "01001", "01010", "01011", "01100", "01101", "01110", "01111",
        "10000", "10001", "10010", "10011", "10100", "10101", "10110", "10111",
        "11000", "11001", "11010", "11011", "11100", "11101", "11110", "11111") ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL d : STD_LOGIC_VECTOR( 4 DOWNTO 0 ) := "00000" ;
    SIGNAL y : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : SegDecoder
        PORT MAP    ( D => d,
                      Y => y ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        FOR i IN 0 TO 31 LOOP
            d <= binary5(i) ;
            WAIT FOR 20 ns ;
            passed := y = glyph(i) ;
            ASSERT passed REPORT "Glyph code " & INTEGER'IMAGE(i) & " mismatch" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        REPORT "M has no code assigned; select and document an encoding before adding its assertion" SEVERITY WARNING ;
        IF errors = 0 THEN
            REPORT "tb_SegDecoder: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_SegDecoder: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
