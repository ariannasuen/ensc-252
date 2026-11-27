-- File: SyncInput.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: synchronizes all button inputs so only one event happens at a time
-- Responsibility: Vijeta Dhalla
-- Adapted material: 2 FF sync from lecture

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY SyncInput IS

	GENERIC ( ACTIVELOW      : BOOLEAN  := TRUE ;      -- for inverting activelow inputs
				 DEBOUNCECYCLES : POSITIVE := 500_000 ) ; -- ~ 10 ms debounce delay
				 
		PORT ( clk        : IN  STD_LOGIC ;       -- main FPGA clock
				 reset      : IN  STD_LOGIC ;       -- hard reset
				 rawinput   : IN  STD_LOGIC ;       -- user's button presses
				 cleaninput : OUT STD_LOGIC ;       -- button input after sync + condition
				 inputclk   : OUT STD_LOGIC ) ;     -- cleaninput is synced to 1 clk pulse
				 
END SyncInput ;

ARCHITECTURE Behavior OF SyncInput IS

	-- to feed into cleaninput
		SIGNAL condition : STD_LOGIC ;
	
	-- 2 FF sync signals
		SIGNAL FF1 : STD_LOGIC := '0' ;
		SIGNAL FF2 : STD_LOGIC := '0' ;
	
	--debounce counter
		SIGNAL debcount : INTEGER RANGE 0 TO DEBOUNCECYCLES := 0;
	
	-- FSM state signal
		TYPE statetype IS ( ARMED,			-- waiting for press
								  RELEASE ) ;  -- waiting for release
		SIGNAL state : statetype := RELEASE ;
	
	-- for player input and clock pulse
		SIGNAL pressreg : STD_LOGIC := '0' ;
		SIGNAL pulsereg : STD_LOGIC := '0' ;

	BEGIN
	
	-- if activelow, invert inputs from activelow to activehigh
		-- '1' = pressed
		-- '0' = not pressed
		PROCESS ( rawinput )
		BEGIN
			IF ( ACTIVELOW = TRUE ) THEN
				condition <= NOT rawinput ;
			ELSE
				condition <= rawinput ;
			END IF ;
		END PROCESS ;
		
	-- FF synchronizer
		PROCESS ( clk )
		BEGIN
			IF rising_edge( clk ) THEN
			
			-- resets any values sitting in FFs from previous run
				IF ( reset = '1' ) THEN
					FF1 <= '0' ;
					FF2 <= '0' ;
			-- feeds cleaninput to both FFs, creates delay that syncs them
				ELSE
					FF1 <= condition ;
					FF2 <= FF1 ;
				END IF ;
				
			END IF ;
		END PROCESS ;
				
	-- debounce, reset, and arm/release FSM
		PROCESS ( clk )
		BEGIN
			IF rising_edge( clk ) THEN
			
			-- resets everything
				IF ( reset = '1' ) THEN
					debcount <= 0 ;
					pressreg <= '0' ;
					pulsereg <= '0' ;
					state <= RELEASE ;
				
			-- pulse is set to 0 on every clock cycle unless a press is detected ( keeps press to 1 clock cycle )
				ELSE
					pulsereg <= '0' ;
					
					CASE state IS
						
						WHEN ARMED =>
							IF FF2 = '1' THEN
								pressreg <= '1' ;
								pulsereg <= '1' ;
								
								debcount <= 0 ;
								state <=  RELEASE ;
							END IF ;
							
						WHEN RELEASE =>
						
							IF FF2 = '1' THEN
								debcount <= 0 ;
							ELSE
								IF (debcount < (DEBOUNCECYCLES - 1) ) THEN
									debcount <= debcount + 1 ;
								ELSE
									debcount <= 0 ;
									pressreg <= '0' ;
									state <= ARMED ;
								END IF ;
							END IF ;
							
					END CASE ;
				
				END IF ;
			
			END IF ;
		END PROCESS ;
		
		cleaninput <= pressreg ;
		inputclk   <= pulsereg ;
		
END Behavior ;