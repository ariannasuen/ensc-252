-- File: DigitCapture.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: to store P1 and P2's stop values
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: from the textbook modulo-8 counter

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY DigitCapture IS
	PORT ( clk     : IN  STD_LOGIC ;
			 sw      : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;
			 stop    : IN  STD_LOGIC ;
			 clock   : OUT STD_LOGIC ;
			 ledr    : OUT STD_LOGIC_VECTOR (9 downto 0) ;
			 capture : OUT STD_LOGIC_VECTOR (3 downto 0) ;
			 result  : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ) ;
END DigitCapture ;

ARCHITECTURE Structure OF DigitCapture IS 

	COMPONENT ClockSpeed IS
		PORT ( clk   : IN  STD_LOGIC ;
				 sw    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;
				 clock : OUT STD_LOGIC ) ;
	END COMPONENT ; 
	
	TYPE state_type IS ( A, B, C, D, E, F, G, H, I, J ) ;
		-- A = 0
		-- B = 1
		-- C = 2
		-- D = 3
		-- E = 4
		-- F = 5
		-- G = 6
		-- H = 7
		-- I = 8
		-- J = 9
		
	SIGNAL y : state_type := A ;
	
	BEGIN
	
	-- sets clock speed to whatever difficulty was chosen
	C0 : ClockSpeed PORT MAP ( clk => clk ,
										sw  => sw ,
										clock => clock ) ;
	
	-- for number cycling from 0 - 9
	PROCESS ( clock )
		BEGIN
			IF rising_edge( clock ) THEN
					CASE y IS
						WHEN A =>
							IF stop = '0' THEN y <= A ;
							ELSE y <= B ;
							END IF ;
						WHEN B =>
							IF stop = '0' THEN y <= B ;
							ELSE y <= C ;	
							END IF ;						
						WHEN C =>
							IF stop = '0' THEN y <= C ;
							ELSE y <= D ;	
							END IF ;
						WHEN D =>
							IF stop = '0' THEN y <= D ;
							ELSE y <= E ;	
							END IF ;
						WHEN E =>
							IF stop = '0' THEN y <= E ;
							ELSE y <= F ;
							END IF ;	
						WHEN F =>
							IF stop = '0' THEN y <= F ;
							ELSE y <= G ;
							END IF ;	
						WHEN G =>
							IF stop = '0' THEN y <= G ;
							ELSE y <= H ;
							END IF ;	
						WHEN H =>
							IF stop = '0' THEN y <= H ;
							ELSE y <= I ;	
							END IF ;
						WHEN I =>
							IF stop = '0' THEN y <= I ;
							ELSE y <= J ;
							END IF ;
						WHEN J =>
							IF stop = '0' THEN y <= J ;
							ELSE y <= A ;
							END IF ;
					END CASE ;
				END IF ;
			END PROCESS ;
	
-- ** use SegDecoder?	
	-- for digit capture
		-- capture stores for score calculation
		-- result stores for result display
	PROCESS ( y )
	BEGIN
		CASE y IS
			WHEN A =>
				ledr(0) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0000" ;
					result = "1000000" ;
				END IF ;
			WHEN B =>
				ledr(1) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0001" ;
					result = "1111001" ;
				END IF ;						
			WHEN C =>
				ledr(2) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0010" ;
					result = "0100100" ;
				END IF ;
			WHEN D =>
				ledr(3) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0011" ;
					result = "0110000" ;
				END IF ;	
			WHEN E =>
				ledr(4) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0100" ;
					result = "0011001" ;
				END IF ;
			WHEN F =>
				ledr(5) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0101" ;
					result = "0010010" ;
				END IF ;
			WHEN G =>
				ledr(6) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0110" ;
					result = "0000010" ;
				END IF ;
			WHEN H =>
				ledr(7) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "0111" ;
					result = "1111000" ;
				END IF ;
			WHEN I =>
				ledr(8) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "1000" ;
					result = "0000000" ;
				END IF ;
			WHEN J =>
				ledr(9) = '1' ;
				ledr <= ( others = '0' ) ;
				IF stop = '0' THEN
					capture = "1001" ;
					result = "0011000" ;
				END IF ;
		END CASE ;

END Structure ;
	
	
	