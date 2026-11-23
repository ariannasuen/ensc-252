-- File: ClockSpeed.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: to store easy, medium, and hard clock speeds
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY ClockSpeed IS
	PORT ( clk   : IN  STD_LOGIC ;
			 sw    : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ;
			 clock : OUT STD_LOGIC ) ;
END ClockSpeed;

ARCHITECTURE Structure OF ClockSpeed IS

	COMPONENT PreScale IS
			GENERIC ( N : INTEGER := 25 ) ;
			PORT 	  ( InClock  : IN  STD_LOGIC  ;
						 OutClock : OUT STD_LOGIC ) ;
	END COMPONENT ;
	
	SIGNAL speed : STD_LOGIC_VECTOR (2 downto 0) ;
	
	BEGIN
	
	-- easy speed ~ 1.3 s
	S0 : PreScale GENERIC MAP ( N => 26 ) 
						  PORT MAP ( InClock  => clk ;
										 OutClock => speed(0) ) ;
	
	-- medium speed ~ 0.6s
	S1 : PreScale GENERIC MAP ( N => 25 ) 
						  PORT MAP ( InClock  => clk ;
										 OutClock => speed(1) ) ;
	
	-- hard speed ~ 0.3 s
	S2 : PreScale GENERIC MAP ( N => 24 ) 
						  PORT MAP ( InClock  => clk ;
										 OutClock => speed(2) ) ;
										 
	PROCESS ( clk )
		-- 001 = easy
		IF ( rising_edge( clk ) AND sw = "001" ) THEN
			clock <= speed(0) ;
		-- 010 = medium
		ELSIF ( rising_edge( clk ) AND sw = "010" ) THEN
			clock <= speed(1) ;
		-- 100 = hard
		ELSIF ( rising_edge( clk ) AND sw = "100" ) THEN
			clock <= speed(2) ;
		ELSE
			clock <= speed(0) ;
		END IF;
	END PROCESS ;
										 
END Structure ; 