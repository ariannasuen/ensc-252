-- File: tb_SegDecoder.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: testSegDecoder
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_SegDecoder IS
END tb_SegDecoder ;

ARCHITECTURE test OF tb_SegDecoder IS

    COMPONENT SegDecoder IS
        PORT    ( D : IN  STD_LOGIC_VECTOR( 4 DOWNTO 0 ) ;
                  Y : OUT STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;

    SIGNAL d : STD_LOGIC_VECTOR( 4 DOWNTO 0 ) := "00000" ;
    SIGNAL y : STD_LOGIC_VECTOR( 6 DOWNTO 0 ) ;

BEGIN

    DUT : SegDecoder PORT MAP    ( D => d,
                                   Y => y ) ;

    stimulus : PROCESS

    BEGIN

-- test 1: tests outputs for decimal 0-9
        d <= "00000" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1000000" REPORT "Digit 0 mismatch" SEVERITY FAILURE ;

        d <= "00001" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111001" REPORT "Digit 1 mismatch" SEVERITY FAILURE ;

        d <= "00010" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0100100" REPORT "Digit 2 mismatch" SEVERITY FAILURE ;

        d <= "00011" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0110000" REPORT "Digit 3 mismatch" SEVERITY FAILURE ;

        d <= "00100" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0011001" REPORT "Digit 4 mismatch" SEVERITY FAILURE ;

        d <= "00101" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0010010" REPORT "Digit 5 mismatch" SEVERITY FAILURE ;

        d <= "00110" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0000010" REPORT "Digit 6 mismatch" SEVERITY FAILURE ;

        d <= "00111" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111000" REPORT "Digit 7 mismatch" SEVERITY FAILURE ;

        d <= "01000" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0000000" REPORT "Digit 8 mismatch" SEVERITY FAILURE ;

        d <= "01001" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0011000" REPORT "Digit 9 mismatch" SEVERITY FAILURE ;


-- test 2: tests letter / symbol outputs
        d <= "01010" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0001000" REPORT "Code 10 mismatch" SEVERITY FAILURE ;

        d <= "01011" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0000110" REPORT "Code 11 mismatch" SEVERITY FAILURE ;

        d <= "01100" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0010000" REPORT "Code 12 mismatch" SEVERITY FAILURE ;

        d <= "01101" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111001" REPORT "Code 13 mismatch" SEVERITY FAILURE ;

        d <= "01110" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1000111" REPORT "Code 14 mismatch" SEVERITY FAILURE ;

        d <= "01111" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1001000" REPORT "Code 15 mismatch" SEVERITY FAILURE ;

        d <= "10000" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0011100" REPORT "Code 16 mismatch" SEVERITY FAILURE ;

        d <= "10001" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0001100" REPORT "Code 17 mismatch" SEVERITY FAILURE ;

        d <= "10010" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0101111" REPORT "Code 18 mismatch" SEVERITY FAILURE ;

        d <= "10011" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0010010" REPORT "Code 19 mismatch" SEVERITY FAILURE ;

        d <= "10100" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1001110" REPORT "Code 20 mismatch" SEVERITY FAILURE ;

        d <= "10101" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1000001" REPORT "Code 21 mismatch" SEVERITY FAILURE ;

        d <= "10110" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0011001" REPORT "Code 22 mismatch" SEVERITY FAILURE ;

        d <= "10111" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0111111" REPORT "Code 23 mismatch" SEVERITY FAILURE ;

        d <= "11000" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0110111" REPORT "Code 24 mismatch" SEVERITY FAILURE ;

        d <= "11001" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0100001" REPORT "Code 25 mismatch" SEVERITY FAILURE ;

        d <= "11010" ;
        WAIT FOR PERIOD ;
        ASSERT y = "0001001" REPORT "Code 26 mismatch" SEVERITY FAILURE ;

-- test 3: tests blank displays ( "when others" cases )
        d <= "11011" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111111" REPORT "Code 27 must be blank" SEVERITY FAILURE ;

        d <= "11100" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111111" REPORT "Code 28 must be blank" SEVERITY FAILURE ;

        d <= "11101" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111111" REPORT "Code 29 must be blank" SEVERITY FAILURE ;

        d <= "11110" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111111" REPORT "Code 30 must be blank" SEVERITY FAILURE ;

        d <= "11111" ;
        WAIT FOR PERIOD ;
        ASSERT y = "1111111" REPORT "Code 31 must be blank" SEVERITY FAILURE ;


        REPORT "tb_SegDecoder: PASS" SEVERITY NOTE ;

        WAIT ;

    END PROCESS ;

END test ;
