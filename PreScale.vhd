-- File: PreScale.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: component for ClockSpeed.vhd
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: from Prescale.vhd used in Lab 7

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY PreScale IS
	GENERIC ( N : INTEGER := 25 ) ;
	PORT 	  ( InClock  : IN  STD_LOGIC  ;
				 OutClock : OUT STD_LOGIC ) ;
END PreScale ;

ARCHITECTURE Behavioral OF PreScale IS
	
	SIGNAL count_reg : unsigned( N-1 downto 0 ) := ( others => '0' );
	
	BEGIN
		PROCESS(InClock)
		BEGIN
			IF rising_edge(InClock) THEN 
				count_reg <= count_reg + 1 ; 
			END IF ;
		END PROCESS ;
		
	-- assign MSB to output
	OutClock <= count_reg(N-1) ;
	
END Behavioral;  