-- File: MainFSM.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: implements FSM of Reaction Timer
-- Responsibility: Vijeta Dhalla
-- Adapted material: from DisarmSystem in lab 7

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;

ENTITY MainFSM IS
	PORT ( clk     : IN  STD_LOGIC ;                   -- main FPGA clock
			 reset   : IN  STD_LOGIC ;                   -- hard reset, later connected to KEY(3)
			 clear   : IN  STD_LOGIC ;                   -- soft reset, later connected to KEY(2)
			 stop    : IN  STD_LOGIC ;                   -- player stop, later connected to KEY(1)
			 confirm : IN  STD_LOGIC ;                   -- speed confirm, later connected to KEY(0)
			 
		-- for set up states ( SelectSpeed and HoldDisplay )
			 validspeed   : IN  STD_LOGIC ;               -- '1' if speed is one-hot encoded value
			 invalidspeed : OUT STD_LOGIC ;               -- '1' is speed is an invalid code
			 
			 holdend      : IN  STD_LOGIC ;               -- '1' if HEX display is done
			 holdenable   : OUT STD_LOGIC ;               -- '1' when HEX display is ON
			 holdclear    : OUT STD_LOGIC ;               -- restarts the interval at the start of each state
			 
			 latch        : OUT STD_LOGIC ;               -- locks in speed, target, and startdigit for the game
			 
		-- for mod-10 counter ( NumberCycle )
			 sequenceload : OUT STD_LOGIC ;               -- for player READY states
			 sequencerun  : OUT STD_LOGIC ;               -- for player RUN states
			 
		-- for digit capture ( CaptureResult )
			 P1stop  : OUT STD_LOGIC ;                    -- accepts P1capture
			 P2stop  : OUT STD_LOGIC ;                    -- accepts P2capture
			 P1clear : OUT STD_LOGIC ;                    -- clears P1result
			 P2clear : OUT STD_LOGIC ;                    -- clears P2result
			
		-- for win conditions ( CompareScore )
			 comparee : OUT STD_LOGIC ;                    -- for "COMPARE" state
			
		-- FSM variables
			 statecode    : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ; -- for FSM states
			 activeplayer : OUT STD_LOGIC 	) ;                 -- '0' for P1, '1' for P2
			  

END MainFSM ; 

ARCHITECTURE Behavior OF MainFSM IS

		TYPE state_type IS ( SPEEDSELECT ,  -- idle / choose speed difficulty
									SPEEDDISP ,    -- displays chosen speed
									TARGETDISP ,   -- displays random target number
									P1READY ,      -- P1 confirms turn start
									P1PLAY ,       -- P1's turn 
									P1RESULT ,     -- P1 turn's result
									P2READY ,      -- P2 confirms turn start
									P2PLAY ,       -- P2's turn
									P2RESULT ,     -- P2 turn's result
									COMPARE ) ;    -- chooses winner/tie based off results
									
		SIGNAL state : state_type := SPEEDSELECT ;
		
	BEGIN
		
	-- priority: hardrst > softrst > stop  > confirm > holdend

	-- state progression
		PROCESS ( clk )
		BEGIN
			IF rising_edge ( clk ) THEN
					
				IF ( reset = '1' ) THEN
					state <= SPEEDSELECT ;
					
				ELSE
				
					CASE state IS
					
						WHEN SPEEDSELECT =>
				
							IF ( validspeed = '1' AND confirm = '1' ) THEN
								state <= SPEEDDISP ;
							END IF ;

						WHEN SPEEDDISP =>
						
							IF ( holdend = '1' ) THEN
								state <= TARGETDISP ;
							END IF ;
								
						WHEN TARGETDISP =>
						
							IF ( holdend = '1' ) THEN
								state <= P1READY ;
							END IF ;
						
						WHEN P1READY =>
							
							IF ( clear = '1' ) THEN
								state <= P1READY ;
							ELSIF ( confirm = '1' ) THEN
								state <= P1PLAY ;
							END IF ;
						
						WHEN P1PLAY =>
						
							IF ( clear = '1' ) THEN
								state <= P1READY ;
							ELSIF ( stop= '1' ) THEN
								state <= P1RESULT ;
							END IF ;
						
						WHEN P1RESULT =>
							
							IF ( clear = '1' ) THEN
								state <= P1READY ;
							ELSIF ( holdend = '1' ) THEN
								state <= P2READY ;
							END IF ;
						
						WHEN P2READY =>
							
							IF ( clear = '1' ) THEN
								state <= P2READY ;
							ELSIF ( confirm = '1' ) THEN
								state <= P2PLAY ;
							END IF ;
						
						WHEN P2PLAY =>
							
							IF ( clear = '1' ) THEN
								state <= P2READY ;
							ELSIF ( stop= '1' ) THEN
								state <= P2RESULT ;
							END IF ;
						
						WHEN P2RESULT =>
				
							IF ( clear = '1' ) THEN
								state <= P2READY ;
							ELSIF ( holdend = '1' ) THEN
								state <= COMPARE ;
							END IF ;
						
						WHEN COMPARE =>
						
							IF ( confirm = '1' ) THEN
								state <= SPEEDSELECT ;
							END IF ;
						
						WHEN OTHERS =>
						
							state <= SPEEDSELECT ;	
						
					END CASE ;
				END IF ;
			END IF ;
		END PROCESS ;
		
	-- moore type ( state dependent only )
		PROCESS ( state )
		BEGIN 
		
		-- initialize variables
			statecode <= "0000" ;
				-- "0000" = SPEEDSELECT
				-- "0001" = SPEEDDISP
				-- "0011" = TARGETDISP
				-- "0010" = P1READY
				-- "0110" = P1PLAY
				-- "0111" = P1RESULT
				-- "0101" - P2READY
				-- "0100" = P2PLAY
				-- "1100" - P2RESULT
				-- "1101" = COMPARE
			activeplayer <= '0' ;
			comparee <= '0' ;
			
			holdenable <= '0' ;
			
			sequenceload <= '0' ;
			sequencerun  <= '0' ;
			
			P1clear <= '0' ;
			P2clear <= '0' ;
			
			CASE state IS
			
				WHEN SPEEDSELECT =>
					statecode <= "0000" ;
					
					P1clear <= '1' ;
					P2clear <= '1' ;

				WHEN SPEEDDISP =>
					statecode <= "0001" ;
					
					holdenable <= '1' ;
					
					P1clear <= '1' ;
					P2clear <= '1' ;
				
				WHEN TARGETDISP =>
					statecode <= "0011" ;
					
					holdenable <= '1' ;
					
					P1clear <= '1' ;
					P2clear <= '1' ;

				WHEN P1READY =>
					statecode <= "0010" ;
					
					sequenceload <= '1' ;
					
					P1clear <= '1' ;
					P2clear <= '1' ;

				WHEN P1PLAY =>
					statecode <= "0110" ;
				
					sequencerun  <= '1' ;
					
					P1clear <= '0' ;
					P2clear <= '1' ;
	
				WHEN P1RESULT =>
					statecode <= "0111" ;
					
					holdenable <= '1' ;
					
					P1clear <= '0' ;
					P2clear <= '1' ;
				
				WHEN P2READY =>
					statecode <= "0101" ;
				
					activeplayer <= '1' ;
					
					sequenceload <= '1' ;
					
					P1clear <= '0' ;
					P2clear <= '1' ;

				WHEN P2PLAY =>
					statecode <= "0100" ;
				
					activeplayer <= '1' ;
					
					sequencerun  <= '1' ;
					
					P1clear <= '0' ;
					P2clear <= '0' ;
					
				WHEN P2RESULT=>
					statecode <= "1100" ;
				
					activeplayer <= '1' ;
					
					holdenable <= '1' ;
					
					P1clear <= '0' ;
					P2clear <= '0' ;
				
				WHEN COMPARE=>
					statecode <= "1101" ;

					comparee  <= '1' ;
				
				WHEN OTHERS =>
					NULL ;

			END CASE ;
		END PROCESS ;
		
		
	-- mealy type outputs ( state + input dependent )
		PROCESS ( state, reset, clear, stop, confirm, validspeed )
		BEGIN
		
		-- initialize values
			latch        <= '0' ;
			invalidspeed <= '0' ;
			P1stop       <= '0' ;
			P2stop       <= '0' ;
			
			IF ( reset = '0' ) THEN
					
					CASE state IS
					
						WHEN SPEEDSELECT =>
						
							IF ( confirm = '1' ) THEN
							
								IF ( validspeed = '1' ) THEN
									latch <= '1' ;
								ELSE
									invalidspeed <= '1' ;
								END IF ;
								
							END IF ;

						WHEN P1PLAY =>
						
							IF ( stop = '1' AND clear = '0' ) THEN
								P1stop <= '1' ;
							END IF ;
						
						WHEN P2PLAY =>
						
							IF ( stop = '1' AND clear = '0' ) THEN
								P2stop <= '1' ;
							END IF ;

						WHEN OTHERS =>
						
							NULL ;
						
					END CASE ;
					
			END IF ;
		END PROCESS ;
		
	-- display intervals
		PROCESS ( state, reset, clear, stop, confirm, validspeed, holdend )
		BEGIN
		
			holdclear <= '0' ;
			
			IF ( reset = '0' ) THEN
			
				CASE state IS
				
					WHEN SPEEDSELECT =>
					
						IF ( confirm = '1' AND validspeed = '1') THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN SPEEDDISP =>
					
						IF ( holdend = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN TARGETDISP =>
					
						IF ( holdend = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P1READY =>
					
						IF ( clear = '1' OR confirm = '1') THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P1PLAY =>
					
						IF ( clear = '1' OR stop = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P1RESULT =>
					
						IF ( clear = '1' OR holdend = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P2READY =>
					
						IF ( clear = '1' OR confirm = '1') THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P2PLAY =>
					
						IF ( clear = '1' OR stop = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN P2RESULT =>
					
						IF ( clear = '1' OR holdend = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
						
					WHEN COMPARE =>
					
						IF ( confirm = '1' ) THEN
							holdclear <= '1' ;
						END IF ;
					
					WHEN OTHERS =>
						holdclear <= '0' ;
						
				END CASE ;
			END IF ;
		END PROCESS ;
					
END Behavior ;						
