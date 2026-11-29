-- File: SyncReset.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: syncs hard reset
-- Responsibility: Vijeta Dhalla
-- Adapted material: none
	 
LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY SyncReset IS

	GENERIC ( ACTIVELOW : BOOLEAN  := TRUE ) ; -- converts activelow buttons
	PORT 	  ( clk    : IN  STD_LOGIC ;         -- main FPGA clock
				 rawrst : IN  STD_LOGIC ;         -- user input hard reset
				 reset  : OUT STD_LOGIC ) ;       -- synced hard reset
				 
END SyncReset ;

ARCHITECTURE Behavior OF SyncReset IS

	-- reset request
		SIGNAL rst : STD_LOGIC ;

	-- synchronizer FFs
		SIGNAL FF1 : STD_LOGIC := '1';
		SIGNAL FF2 : STD_LOGIC := '1';
		
BEGIN

	-- inverts inputs
	-- '1' = pressed
	-- '0' = not pressed
		PROCESS ( rawrst )
		BEGIN
			 IF ( ACTIVELOW = TRUE ) THEN
				  rst <= NOT rawrst ;
			 ELSE
				  rst <= rawrst ;
			 END IF ;
		END PROCESS ;
	
	-- syncs reset by feeding through 2 FFs
		PROCESS ( clk, rst )
		BEGIN
			 IF ( rst = '1' ) THEN
				  FF1 <= '1' ;
				  FF2 <= '1' ;
			 ELSIF rising_edge( clk ) THEN
				  FF1 <= '0' ;
				  FF2 <= FF1 ;
			 END IF ;
		END PROCESS ;
	
-- map signal to output
	reset <= FF2 ;
	
END Behavior ;