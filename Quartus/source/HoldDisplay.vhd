-- File: HoldDisplay.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: implements timed intervals for HEX displays so they don't need FSM inputs to continue
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY HoldDisplay IS

	GENERIC ( HOLDCYCLES : POSITIVE := 75_000_000 ) ; -- ~ 1.5 s
	PORT    ( clk     : IN  STD_LOGIC ;               -- main FPGA clock
				 reset   : IN  STD_LOGIC ;               -- hard reset
				 clear   : IN  STD_LOGIC ;               -- soft reset, restarts interval
				 enable  : IN  STD_LOGIC ;               -- enables display hold
				 holdend : OUT STD_LOGIC ) ;             -- sends out a pulse when the display interval is done

END HoldDisplay ;

ARCHITECTURE Behavior OF HoldDisplay IS

	--  for hold cycles counter
		SIGNAL holdcount : INTEGER RANGE 0 TO HOLDCYCLES := 0;
	
	BEGIN
	
		PROCESS ( clk )
		BEGIN
			IF rising_edge( clk ) THEN
			
				IF ( reset = '1' OR clear = '1' OR enable = '0' ) THEN
					holdcount <= 0 ;
					holdend   <= '0' ;
				ELSE
				
					IF ( holdcount = (HOLDCYCLES - 1) ) THEN
						holdcount <= 0 ;
						holdend   <= '1' ;
					ELSE
						holdcount <= holdcount + 1 ;
						holdend   <= '0' ;
					END IF ;
					
				END IF ;
				
			END IF ;
		END PROCESS ;
		
END Behavior ;