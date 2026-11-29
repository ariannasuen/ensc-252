-- File: DisplayLogic.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: implementsfull HEX and LEDRdisplay
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

-- to be added:
	-- validity check for P1 and P2
	-- validity check for speed ( when KEY(0) is pressed )
	-- reset

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY DisplayLogic IS
    PORT ( clk           : IN  STD_LOGIC;                         -- main FPGA clock
			  reset         : IN  STD_LOGIC;                         -- hard reset
			  activeplayer  : IN  STD_LOGIC;                         -- P1 = 0, P2 = 1
			  speed			 : IN  STD_LOGIC_VECTOR( 2 downto 0 ) ;   -- later connected to SW[2..0]
			  target        : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;
			  P1win         : IN  STD_LOGIC ;
			  P2win         : IN  STD_LOGIC ;
			  tie           : IN  STD_LOGIC ;
			  P1capture     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- P1 captured digit in binary
			  P2capture     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- P2 captured digit in binary
			  statecode     : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- connects to MainFSM's states
			  sequence      : IN  STD_LOGIC_VECTOR( 3 downto 0 ) ;   -- connects counter sequence to LEDR[9..0]
			  P1valid       : IN STD_LOGIC ;
			  P2valid       : IN STD_LOGIC ;
			  P1score       : IN STD_LOGIC_VECTOR( 3 downto 0 ) ;
			  P2score       : IN STD_LOGIC_VECTOR( 3 downto 0 ) ;
			  invalidspeed  : IN STD_LOGIC ;
			  speedreject   : IN STD_LOGIC ;
			  disp0         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(0)
			  disp1         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(1)
			  disp2         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(2)
			  disp3         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(3)
			  disp4         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(4)
			  disp5         : OUT STD_LOGIC_VECTOR( 6 downto 0 ) ;   -- later connected to HEX(5)
			  ledrsig       : OUT STD_LOGIC_VECTOR( 9 downto 0 ) ) ; -- later connected to LEDR[9..0]
END DisplayLogic ;

ARCHITECTURE Behavior OF DisplayLogic IS

	COMPONENT SegDecoder IS
		PORT ( D : IN  std_logic_vector ( 4 downto 0 ) ; 
				 Y : OUT std_logic_vector ( 6 downto 0 ) ) ; 
	END COMPONENT ;
	
	-- to tell HEX displays what to output
	SIGNAL code0 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	SIGNAL code1 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	SIGNAL code2 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	SIGNAL code3 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	SIGNAL code4 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	SIGNAL code5 : STD_LOGIC_VECTOR ( 4 downto 0 ) ;
	
	-- determines HEX outputs based on FSM states
	SIGNAL startdisp   : STD_LOGIC ; -- for SPEEDSELECT
	SIGNAL speeddisp   : STD_LOGIC ; -- for SPEEDDISP
	SIGNAL targetdisp  : STD_LOGIC ; -- for TARGETDISP
	SIGNAL readydisp   : STD_LOGIC ; -- for P1READY, P2READY
	SIGNAL playdisp    : STD_LOGIC ; -- for P1PLAY, P2PLAY (not used?)
	SIGNAL resultdisp  : STD_LOGIC ; -- for P1RESULT, P2RESULT
	SIGNAL comparedisp : STD_LOGIC ; -- for COMPARE
	
	BEGIN
	
	-- maps HEX[5..0]
		H0 : SegDecoder PORT MAP ( D => code0 ,
											Y => disp0 ) ;
		
		H1 : SegDecoder PORT MAP ( D => code1 ,
											Y => disp1 ) ;
											
		H2 : SegDecoder PORT MAP ( D => code2 ,
											Y => disp2 ) ;
											
		H3 : SegDecoder PORT MAP ( D => code3 ,
											Y => disp3 ) ;
											
		H4 : SegDecoder PORT MAP ( D => code4 ,
											Y => disp4 ) ;
											
		H5 : SegDecoder PORT MAP ( D => code5 ,
											Y => disp5 ) ;
	
	-- using state codes:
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
		PROCESS ( statecode , reset )
		BEGIN
		
			IF ( reset = '0' ) THEN
			
				CASE statecode IS
					WHEN "0000" =>
						startdisp   <= '1' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
					WHEN "0001" =>
						startdisp   <= '0' ;
						speeddisp   <= '1' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
					WHEN "0011" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '1' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
					WHEN "0010" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '1' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
			-- needed?
					WHEN "0110" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '1' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
					WHEN "0111" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '1' ;
						comparedisp <= '0' ;
					WHEN "0101" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '1' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
			-- needed??
					WHEN "0100" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '1' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
					WHEN "1100" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '1' ;
						comparedisp <= '0' ;
					WHEN "1101" =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '1' ;
				-- initializes displays to be  off when invalid state
					WHEN OTHERS =>
						startdisp   <= '0' ;
						speeddisp   <= '0' ;
						targetdisp  <= '0' ;
						readydisp   <= '0' ;
						playdisp    <= '0' ;
						resultdisp  <= '0' ;
						comparedisp <= '0' ;
				END CASE ;
				
			ELSE
					   startdisp   <= '0' ;
					   speeddisp   <= '0' ;
					   targetdisp  <= '0' ;
					   readydisp   <= '0' ;
					   playdisp    <= '0' ;
					   resultdisp  <= '0' ;
					   comparedisp <= '0' ;
			END IF ;
		END PROCESS ;
			
		
	PROCESS ( clk )
	BEGIN
		 IF rising_edge( clk ) THEN

			IF ( reset = '1' ) THEN
            code5 <= "11011" ; -- blank
            code4 <= "11011" ;
            code3 <= "11011" ;
            code2 <= "11011" ;
            code1 <= "11011" ;
            code0 <= "11011" ;
			ELSE

			-- speed select
				IF ( startdisp = '1' ) THEN
					 code5 <= "10011" ; -- S
					 code4 <= "10001" ; -- P
					 code3 <= "11000" ; -- =

					 IF ( invalidspeed = '1' ) THEN
						  code2 <= "01011" ; -- E
						  code1 <= "10010" ; -- r
						  code0 <= "10010" ; -- r
					 ELSE
						  code2 <= "10111" ; -- dash
						  code1 <= "10111" ; -- dash
						  code0 <= "10111" ; -- dash
					 END IF ;
				END IF ;
				
			-- speed display
				IF  (speeddisp = '1' ) THEN
					code5 <= "10011" ; -- S
					code4 <= "10001" ; -- P
					code3 <= "11000" ; -- =
					
						IF ( speed = "001" ) THEN
							code2 <= "01011" ; -- E
							code1 <= "01010" ; -- A
							code0 <= "10011" ; -- S
						ELSIF (speed = "010" ) THEN
							code2 <= "01111" ; -- N
							code1 <= "01011" ; -- E
							code0 <= "11001" ; -- d
						ELSE
							code2 <= "11010" ; -- H
							code1 <= "01010" ; -- A
							code0 <= "10010" ; -- r
						END IF ;
				END IF ;
						
			-- target
				IF ( targetdisp = '1' ) THEN
					code5 <= "10100" ; -- t
					code4 <= "01010" ; -- A
					code3 <= "10010" ; -- r
					code2 <= "01100" ; -- g
					code1 <= "11000" ; -- =
					code0 <= '0' & target ;
				END IF ;
					
			-- player confirmation
				IF ( readydisp = '1' ) THEN
					code5 <= "10001" ; -- P
					
						IF ( activeplayer = '0' ) THEN
							code4 <= "00001" ; -- 1
						ELSIF (activeplayer = '1' ) THEN
							code4 <= "00010" ; -- 2
						ELSE
							code4 <= "10111" ; -- dash
						END IF ;
						
					code3 <= "10001" ; -- P
					code2 <= "01110" ; -- L
					code1 <= "01010" ; -- A
					code0 <= "10110" ; -- Y
				END IF ;
				
			-- player resultlt
				IF ( resultdisp = '1' ) THEN
					 code5 <= "10001" ; -- P

					 IF ( activeplayer = '0' ) THEN
						  code4 <= "00001" ; -- 1

						  IF ( P1valid = '1' ) THEN
								code0 <= '0' & P1capture ;
						  ELSE
								code0 <= "10111" ; -- dash
						  END IF ;

					 ELSIF ( activeplayer = '1' ) THEN
						  code4 <= "00010" ; -- 2

						  IF ( P2valid = '1' ) THEN
								code0 <= '0' & P2capture ;
						  ELSE
								code0 <= "10111" ; -- dash
						  END IF ;

					 ELSE
						  code4 <= "10111" ;
						  code0 <= "10111" ;
					 END IF ;

					 code3 <= "01100" ; -- g
					 code2 <= "10000" ; -- o
					 code1 <= "10100" ; -- t
				END IF ;
				
			-- end conditions
				IF ( comparedisp = '1' ) THEN
					code5 <= "10001" ; -- P
					
						IF ( P1win = '1' ) THEN
							code4 <= "00001" ; -- 1
							code3 <= "01110" ; -- L 
							code2 <= "10101" ; -- U
							code1 <= "01101" ; -- I
							code0 <= "01111" ; -- N
						ELSIF ( P2win = '1' ) THEN
							code4 <= "00010" ; -- 2
							code3 <= "01110" ; -- L 
							code2 <= "10101" ; -- U
							code1 <= "01101" ; -- I
							code0 <= "01111" ; -- N
						ELSIF ( tie = '1' ) THEN
							code4 <= "00001" ; -- 1
							code3 <= "00010" ; -- 2
							code2 <= "10100" ; -- t
							code1 <= "01101" ; -- I
							code0 <= "01011" ; -- E
						ELSE
							code4 <= "11011" ; -- blank
							code3 <= "11011" ; -- blank
							code2 <= "11011" ; -- blank
							code1 <= "11011" ; -- blank
							code0 <= "11011" ; -- blank			
						END IF ;
				END IF ;
				

			END IF ;
		END IF ;
	END PROCESS ;
		
		
	-- for LEDR implementation
		-- sequence = 0-9 in binary
	PROCESS ( playdisp , sequence, reset )
	BEGIN
		IF ( playdisp = '1' AND reset = '0' ) THEN
			ledrsig <= (others => '0') ;
			
			CASE sequence IS
				WHEN "0000" =>
					ledrsig(0) <= '1' ;
				WHEN "0001" =>
					ledrsig(1) <= '1' ;
				WHEN "0010" =>
					ledrsig(2) <= '1' ;
				WHEN "0011" =>
					ledrsig(3) <= '1' ;
				WHEN "0100" =>
					ledrsig(4) <= '1' ;
				WHEN "0101" =>
					ledrsig(5) <= '1' ;
				WHEN "0110" =>
					ledrsig(6) <= '1' ;
				WHEN "0111" =>
					ledrsig(7) <= '1' ;
				WHEN "1000" =>
					ledrsig(8) <= '1' ;
				WHEN "1001" =>
					ledrsig(9) <= '1' ;
				WHEN OTHERS => 
					ledrsig <= (others => '0') ;
			END CASE ;
		ELSE
			ledrsig <= (others => '0');
		END IF ;
	END PROCESS ;
	

END Behavior ;