-- File: WinConditions.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: to calculate if P1 of P2 won the game
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY WinCondtions IS
	PORT ( P1score : IN  STD_LOGIC ;
			 P2score : IN  STD_LOGIC ;
			 disp5   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp4   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp3   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp2   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp1   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ;
			 disp0   : OUT STD_LOGIC_VECTOR (6 DOWNTO 0) ) ;
END WinConditions ;

ARCHITECTURE Structure OF WinConditions IS

	COMPONENT    IS
		-- ** insert whatever play component is 
		-- needs:
		-- P1stop
		-- P2stop
		-- target
	END COMPONENT ;
	
	BEGIN

		-- P1 comparison process
		process(P1stop, target)
		begin
			 if P1stop >= target then
				  P1score <= P1stop - target;
			 else
				  P1score <= target - P1stop;
			 end if;
		end process;
		
		-- P2 comparison process
		process(P2stop, target)
		begin
			 if P2stop >= target then
				  P2score <= P2stop - target;
			 else
				  P2score <= target - P2stop;
			 end if;
		end process;
		
	-- display winners
		
		-- P1 wins
		IF ( P1score > P2score ) THEN
			disp5 <= "0001100" ; -- P
			disp4 <= "1111001" ; -- 1
			disp3 <= "1000111" ; -- L
			disp2 <= "1000001" ; -- U
			disp1 <= "1111001" ; -- I
			disp0 <= "1001000" ; -- N
		
		-- P2 wins
		ELSIF ( P2score > P1score ) THEN
			disp5 <= "0001100" ; -- P
			disp4 <= "0100100" ; -- 2
			disp3 <= "1000111" ; -- L
			disp2 <= "1000001" ; -- U
			disp1 <= "1111001" ; -- I
			disp0 <= "1001000" ; -- N
		
		-- tie
		ELSE
			disp5 <= "0001100" ; -- P
			disp4 <= "1111001" ; -- 1
			disp3 <= "0100100" ; -- 2
			disp2 <= "1000001" ; -- 7
			disp1 <= "1111000" ; -- I
			disp0 <= "0000110" ; -- E	
		END IF ;
		
END Structure ;		