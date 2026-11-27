-- File: NumberCycle.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: 0-9 sequence scaled to ClockSpeed speed
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

-- notes:
	-- add priority: reset > load > stop > enable + seqeunce
	
LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY NumberCycle IS
	PORT ( clk        : IN  STD_LOGIC ;                        -- main FPGA clock
			 reset      : IN  STD_LOGIC ;                        -- hard reset
		    load       : IN  STD_LOGIC ;                        -- loads the "start digit" ( soft reset ) 
		    startdigit : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- latched starting digit
			 enable     : IN  STD_LOGIC ;                        -- enables sequence loop
			 stoptick   : IN  STD_LOGIC ;                        -- stops sequence when stop is pressed
			 stop       : IN  STD_LOGIC ;                        -- later connnects to KEY (1)
			 digit      : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ) ; -- later connects to LEDR[9..0]
END NumberCycle ;

ARCHITECTURE Behavior OF NumberCycle IS
	
	-- unsigned 4 digit register
	SIGNAL reg : unsigned( 3 downto 0) := ( others => '0' ) ;
	
	BEGIN
	
		PROCESS ( clk ) 
		BEGIN
			IF rising_edge( clk ) THEN
			
				-- resets value if hard reset
				IF ( reset = '1' ) THEN
					reg <= ( others => '0' ) ;
				
				ELSIF ( load = '1' ) THEN
					-- converts the startdigit into an unsigned number for later win condition comparison
					IF ( unsigned( startdigit ) <= unsigned("1001") ) THEN
						reg <= unsigned(startdigit) ;
					-- sets as 0 if an invalid number
					ELSE
						reg <= ( others => '0' ) ;
					END IF ;
				
				-- (for priority) saves current register value when player presses stop
				ELSIF ( stop = '1' ) THEN
					reg <= reg ;
				
				
				ELSIF ( enable = '1' AND stoptick = '1' ) THEN
					-- if register is 9, wrap it back to 0 on the next prescaler clock edge
					IF ( reg = unsigned("1001") ) THEN
						reg <= ( others => '0' ) ;
					-- increases register everytime prescaler clock has rising edge
					ELSE
						reg <= reg + 1 ;
					END IF ;
				END IF ;
				
			END IF ;
		END PROCESS ;
	
	-- sets register value as player's captured digit 
	digit <= STD_LOGIC_VECTOR( reg );
	
END Behavior ;
