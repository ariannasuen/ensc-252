-- File: PlayerTurn.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: for each player turn
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY PlayerTurn IS
	PORT ( clk     : IN  STD_LOGIC ;
			 sw      : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;
			 stop    : IN  STD_LOGIC ;
			 clock   : OUT STD_LOGIC ;
			 ledr    : OUT STD_LOGIC_VECTOR (9 downto 0) ;
			 P1stop  : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ;
			 P2stop  : OUT STD_LOGIC_VECTOR (3 downto 0 ) ;
			 disp5   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp4   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp3   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp2   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp1   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp0   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ) ;
END PlayerTurn ;

ARCHITECTURE Structure OF PlayerTurn IS

	COMPONENT DigitCapture IS
		PORT ( clk     : IN  STD_LOGIC ;
				 sw      : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;
				 stop    : IN  STD_LOGIC ;
				 clock   : OUT STD_LOGIC ;
				 ledr    : OUT STD_LOGIC_VECTOR (9 downto 0) ;
				 capture : OUT STD_LOGIC_VECTOR (3 downto 0) ;
				 result  : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ) ;
	END COMPONENT ;
	
	SIGNAL P1result : STD_LOGIC_VECTOR (6 downto 0) ;
	SIGNAL P2result : STD_LOGIC_VECTOR (6 downto 0) ;
	
	BEGIN
	
	D1 : DigitCapture PORT MAP ( clk     => clk ,
										  sw      => sw ,
										  stop    => stop ,
										  clock   => clock ,
										  ledr    => ledr ,
										  capture => P1stop ,
										  result  => P1result ) ;
										  
	D2 : DigitCapture PORT MAP ( clk     => clk ,
										  sw      => sw ,
										  stop    => stop ,
										  clock   => clock ,
										  ledr    => ledr ,
										  capture => P2stop ,
										  result  => P2result ) ;
										  
	-- if P1's turn
		disp5 <= "0001100" ; -- P
		disp4 <= "1111001" ; -- 1
		disp3 <= "0010000" ; -- g
		disp2 <= "0011100" ; -- o
		disp1 <= "1001110" ; -- t
		disp0 <= P1result ;
	
	-- if P2's turn
		disp5 <= "0001100" ; -- P
		disp4 <= "0100100" ; -- 2
		disp3 <= "0010000" ; -- g
		disp2 <= "0011100" ; -- o
		disp1 <= "1001110" ; -- t
		disp0 <= P2result ;
										  
END Structure ;