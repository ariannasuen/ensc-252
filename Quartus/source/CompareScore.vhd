-- File: CompareScore.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: compares P1 and P2 scores to choose winner
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY CompareScore IS
	PORT ( clk           : IN   STD_LOGIC ;                         -- main FPGA clock
			 reset         : IN   STD_LOGIC ;                         -- hard reset
			 enable        : IN   STD_LOGIC ;                         -- for MainFSM states
			 target        : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;
			 P1capture     : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- P1 captured digit in binary
			 P2capture     : IN   STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- P2 captured digit in binary
			 P1score       : OUT  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- calculated from | P1capture - target |
			 P2score       : OUT  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- calculated from | P2capture - target |
			 P1win         : OUT  STD_LOGIC ;                        -- '1' if P1 wins
			 P2win         : OUT  STD_LOGIC ;                        -- '1' if P2 wins
			 tie           : OUT  STD_LOGIC ) ;                      -- '1' if P1score = P2score
END CompareScore ;
	
ARCHITECTURE Behavior OF CompareScore IS

    -- UNSIGNED copies of the inputs
		 SIGNAL utarget        : unsigned( 3 downto 0 );
		 SIGNAL uP1capture     : unsigned( 3 downto 0 );
		 SIGNAL uP2capture     : unsigned( 3 downto 0 );

	-- for P1/P2 score calculations
		 SIGNAL P1dif : unsigned( 3 downto 0 );
		 SIGNAL P2dif : unsigned( 3 downto 0 );

	-- win condition signals
		 SIGNAL P1result  : STD_LOGIC;
		 SIGNAL P2result  : STD_LOGIC;
		 SIGNAL tieresult : STD_LOGIC;

	BEGIN

	-- convert given inputs to unsigned for calulations
		utarget <= unsigned( target ) ;
		uP1capture <= unsigned( P1capture ) ;
		uP2capture <= unsigned( P2capture ) ;

		-- P1score absolute value calculations
			PROCESS ( utarget, uP1capture )
			BEGIN
				IF ( uP1capture >= utarget ) THEN
					P1dif <= uP1capture - utarget ;
				ELSE
					P1dif <= utarget - uP1capture ;
				END IF ;
			END PROCESS ;
			
		-- P2score absolute valuecalculations
			PROCESS ( utarget, uP2capture )
			BEGIN
				IF ( uP2capture >= utarget ) THEN
					P2dif <= uP2capture - utarget ;
				ELSE
					P2dif <= utarget - uP2capture ;
				END IF ;
			END PROCESS ;
			
		-- calculate win conditions
			PROCESS ( P1dif, P2dif )
			BEGIN
				P1result <= '0';
				P2result <= '0';
				tieresult <= '0';

				IF ( P1dif < P2dif ) THEN
					P1result <= '1';
				ELSIF ( P2dif < P1dif ) THEN
					P2result <= '1';
				ELSE
					tieresult <= '1';
				END IF;
			END PROCESS;
			
	--priority: hardreset > enable
		-- assigns calculated win conditions 
			PROCESS ( clk )
			BEGIN
				IF rising_edge( clk ) THEN
				
					IF ( reset = '1' OR enable = '0' ) THEN
					
					-- initialize to 0
						P1score <= "0000";
						P2score <= "0000";
						P1win   <= '0';
						P2win   <= '0';
						tie     <= '0';
					ELSE
						P1score <= STD_LOGIC_VECTOR( P1dif );
						P2score <= STD_LOGIC_VECTOR( P2dif );

						P1win <= P1result;
						P2win <= P2result;
						tie   <= tieresult;
					END IF ;
					
				END IF;
			END PROCESS ;

END Behavior ;
					
	
	

			  
