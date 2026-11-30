-- File: SelectSpeed.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: stores and syncs chosen speed throughout game
-- Responsibility: Vijeta Dhalla
-- Adapted material: 2 FF sync from lecture

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY SelectSpeed IS

	GENERIC ( STABLECYCLES : POSITIVE := 500_000 ) ;                -- ~ 10 ms
	PORT    ( clk          : IN  STD_LOGIC ;                        -- main FPGA clock
				 reset        : IN  STD_LOGIC ;                        -- hard reset
				 speedselect  : IN  STD_LOGIC_VECTOR( 2 downto 0 ) ;   -- raw player input, from ClockSpeed, later connected to SW[2..0]
				 latch        : IN  STD_LOGIC ;                        -- connects to MainFSM states
				 validspeed   : OUT STD_LOGIC ;                        -- '1' for one-hot encoded states
				 invalidspeed : OUT STD_LOGIC ;                        -- '1' for invalid states
				 syncspeed    : OUT STD_LOGIC_VECTOR( 2 downto 0 ) ;   -- synced/cleaned up playerinput
				 speedlatch   : OUT STD_LOGIC_VECTOR( 2 downto 0 ) ) ; -- speed saved for the whole game
				 
END SelectSpeed ;

ARCHITECTURE Behavior OF SelectSpeed IS

	-- for stablecycles counter
		SIGNAL stablecount : INTEGER RANGE 0 TO STABLECYCLES := 0;

	-- 2 FFs to sync input
		SIGNAL FF1 : STD_LOGIC_VECTOR( 2 downto 0 ) := "000" ;
		SIGNAL FF2 : STD_LOGIC_VECTOR( 2 downto 0 ) := "000" ;
	
	-- speed codes
		SIGNAL rawinput   : STD_LOGIC_VECTOR( 2 downto 0 ) := "000" ;
		SIGNAL cleaninput : STD_LOGIC_VECTOR( 2 downto 0 ) := "000" ;
		SIGNAL ready : STD_LOGIC := '1' ;
		
	-- latched speed, initialized to easy
		SIGNAL speedreg : STD_LOGIC_VECTOR( 2 downto 0 ) := "001" ;


	BEGIN

		PROCESS ( clk )
		BEGIN
			IF rising_edge(clk) THEN

			-- priority: reset > latch
				IF ( reset = '1' ) THEN
					rawinput    <= "000" ;
					cleaninput  <= "000" ;
					ready			<= '0' ;
					stablecount <= 0 ;
					
					FF1 <= "000" ;
					FF2 <= "000" ;

				-- default speed is easy
					speedreg <= "001" ;
						
				ELSE
					FF1 <= speedselect ;
					FF2 <= FF1 ;

				-- intitialize process
					IF ( FF2 /= rawinput ) THEN
						rawinput <= FF2 ;
						stablecount <= 0 ;
						ready <= '0' ;
					ELSE

					-- implements wait time for clean input
						IF ( stablecount < (STABLECYCLES - 1) ) THEN
							stablecount <= stablecount + 1;
						ELSE
					-- after wait time, input is received via signals
							cleaninput  <= rawinput ;
							stablecount <= STABLECYCLES ;
							ready <= '1' ;
						END IF ;
					
					END IF ;

				-- latches current input via speedreg
					IF ( latch = '1' AND ready = '1' AND  (cleaninput = "001" OR cleaninput = "010" OR cleaninput = "100") ) THEN
							speedreg <= cleaninput ;
					END IF ;
					
				END IF ;
			END IF ;
		END PROCESS ;
		
		PROCESS ( cleaninput, ready ) 
		BEGIN
		
			validspeed   <= '0' ;
			invalidspeed <= '0' ;
			
			IF ( ready = '1' ) THEN
			
				IF ( cleaninput = "001" OR cleaninput = "010" OR cleaninput = "100" ) THEn
					validspeed <= '1' ;
				ELSE
					invalidspeed <= '1' ;
				END IF ;
				
			END IF ;
			
		END PROCESS ;
				
-- connects signals to input
	syncspeed  <= cleaninput ;
	speedlatch <= speedreg ;

END Behavior ;
				 
				 
				 
				 
