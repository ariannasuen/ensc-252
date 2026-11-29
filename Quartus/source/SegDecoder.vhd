-- File: SegDecoder.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: uses a decoder to implement HEX displays
-- Responsibility: Vijeta Dhalla
-- Adapted material: from SegDecoder used in labs

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;

ENTITY SegDecoder IS
	PORT ( D : IN  std_logic_vector ( 4 downto 0 ) ; 
			 Y : OUT std_logic_vector ( 6 downto 0 ) ) ; -- later connects to HEX(n)
END SegDecoder ;

ARCHITECTURE Behavioral OF SegDecoder IS

	BEGIN
		WITH D SELECT

		-- active-low logic
			Y <=  "1000000" when "00000" , -- 0
					"1111001" when "00001" , -- 1
					"0100100" when "00010" , -- 2
					"0110000" when "00011" , -- 3
					"0011001" when "00100" , -- 4
					"0010010" when "00101" , -- 5
					"0000010" when "00110" , -- 6
					"1111000" when "00111" , -- 7
					"0000000" when "01000" , -- 8
					"0011000" when "01001" , -- 9
					
					"0001000" when "01010" , -- A
					"0100001" when "11001" , -- d
					"0000110" when "01011" , -- E
					"0010000" when "01100" , -- g
					"0001001" when "11010" , -- H
					"1111001" when "01101" , -- I
					"1000111" when "01110" , -- L
					"1001000" when "01111" , -- N
					"0011100" when "10000" , -- o
					"0001100" when "10001" , -- P
					"0101111" when "10010" , -- r
					"0010010" when "10011" , -- S
					"1001110" when "10100" , -- t
					"1000001" when "10101" , -- U
					"0011001" when "10110" , -- Y
				
					"0111111" when "10111" , -- dash
					"0110111" when "11000" , -- equals sign
					"1111111" when "11011" , -- blank
					
					"1111111" when others ; -- outputs "blank" for invalid D inputs
					
END Behavioral ; 
