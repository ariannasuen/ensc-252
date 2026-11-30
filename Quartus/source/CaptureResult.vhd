-- File: CaptureResult.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: component to capture a player's result
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;

ENTITY CaptureResult IS
	PORT ( clk      : IN  STD_LOGIC ;                       -- main FPGA clock
			 reset    : IN  STD_LOGIC ;                       -- hard reset
			 clear    : IN  STD_LOGIC ;                       -- soft reset
			 flag     : IN  STD_LOGIC ;							  -- connects to MainFSM
			 stop     : IN  STD_LOGIC ;                       -- later connected to KEY(1)
			 sequence : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;  -- counter sequence 0-9
			 capture  : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ;  -- binary, players result
			 valid    : OUT STD_LOGIC ) ;                     -- validity check for capture functionality
END CaptureResult ;

ARCHITECTURE Behavior OF CaptureResult IS

	SIGNAL validsig   : STD_LOGIC := '0';
-- 4-bit register
	SIGNAL capturesig : STD_LOGIC_VECTOR( 3 downto 0 ) := (OTHERS => '0') ;

	BEGIN
	
-- priority: hard reset > soft reset > stop
		PROCESS ( clk ) 
		BEGIN
			IF rising_edge( clk ) THEN
				
				IF ( reset = '1' OR clear = '1' ) THEN
					capturesig <= "0000" ;
					validsig   <= '0' ;				
				ELSIF ( flag = '1' AND stop = '1' AND validsig = '0' ) THEN
					capturesig <= sequence ;
					validsig <= '1' ;
				END IF ;
		
			END IF ;
		END PROCESS ;

-- connect signals back to outputs
	capture <= capturesig ;
	valid   <= validsig ;

END Behavior ;
			 
