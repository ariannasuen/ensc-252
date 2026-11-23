-- File: MainFSM.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: to house main structure of ReactionTimer
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: based from DisarmSystem in Lab7

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY MainFSM IS
	PORT ( clk     : IN  STD_LOGIC ;
			 hardrst : IN  STD_LOGIC ;
			 softrst : IN  STD_LOGIC ;
			 ) ;
END MainFSM ;

ARCHITECTURE Structure OF MainFSM IS 

	-- FSM states
	TYPE state_type IS ( A, B, C, D, E, F, G, H ) ;
		-- A = setup / idle
		-- B = P1 plays
		-- C = P1 score
		-- D = P2 plays
		-- E = P2 score
		-- F = compare scores
		-- G,H = dont care
	
	-- initializes beginning state as "setup / idle" state
	SIGNAL y : state_type := A ;
	
	BEGIN
		
		-- progression through states
			-- if hardrst is pressed, goes back to start
			-- if softrst is pressed, goes back to start of player's turn
		PROCESS ( clk )
		BEGIN
			IF rising_edge(clk) THEN
					CASE y IS
						WHEN A =>
							IF hardrst = '0' THEN y <= A ;
							ELSE                  y <= B ;
							END IF ;
						WHEN B =>
							IF    hardrst = '0' THEN y <= A ;
							ELSIF softrst = '0' THEN y <= B ;
							ELSE                     y <= C ;
							END IF ;
						WHEN C =>
							IF    hardrst = '0' THEN y <= A ;
							ELSIF softrst = '0' THEN y <= B ;
							ELSE                     y <= D ;
							END IF ;
						WHEN D =>
							IF    hardrst = '0' THEN y <= A ;
							ELSIF softrst = '0' THEN y <= D ;
							ELSE                     y <= E ;
							END IF ;
						WHEN E =>
							IF    hardrst = '0' THEN y <= A ;
							ELSIF softrst = '0' THEN y <= D ;
							ELSE                     y <= F ;
							END IF ;
						WHEN F =>
							y <= A ;
						WHEN G =>
							y <= A ;
						WHEN H =>
							y <= A ;
					END CASE ;
				END IF ;
			END PROCESS ;
		
	-- what each state does	
		PROCESS ( y )
		BEGIN
			CASE y IS
				WHEN A =>
							
							
				WHEN B =>
							
							
				WHEN C =>
							
							
				WHEN D =>
							
							
				WHEN E =>
						
						
				WHEN F =>
					
					
				WHEN G =>
							
							
				WHEN H =>
							
							
			END CASE ;
		END PROCESS ;
		
END Structure ;
			
	
			 