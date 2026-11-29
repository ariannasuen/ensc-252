-- File: TargetLSFR.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla
-- Purpose: generates target number
-- Responsibility: Vijeta Dhalla
-- Adapted material: none

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY TargetLFSR IS

	GENERIC ( SEED : STD_LOGIC_VECTOR( 15 downto 0 ) := "1010110011100001" ) ;
	PORT 	  ( clk        : IN  STD_LOGIC ;                         -- main FPGA clock
				 reset      : IN  STD_LOGIC ;                         -- hard reset
				 latch      : IN  STD_LOGIC ;                         -- connects to MainFSM
				 target     : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ; 
				 startdigit : OUT STD_LOGIC_VECTOR( 3 downto 0 ) ) ;  -- latched starting digit for mod-10 counters
				 
END TargetLFSR ;

ARCHITECTURE Behavior OF TargetLFSR IS 

	-- 16-bit register
		SIGNAL lfsr : STd_LOGIC_VECTOR( 15 downto 0 ) := SEED ;
	
	-- target signals
		SIGNAL targetreg   : STD_LOGIC_VECTOR( 3 downto 0 ) := "0000" ;
		SIGNAL targetlatch : STD_LOGIC_VECTOR( 3 downto 0 ) := "0000" ;
		
	-- startdigit signals
		SIGNAL startdigitreg   : STD_LOGIC_VECTOR( 3 downto 0 ) := "0000" ;
		SIGNAL startdigitlatch : STD_LOGIC_VECTOR( 3 downto 0 ) := "0000" ;
		
	
	BEGIN
	
		PROCESS ( clk )
		BEGIN
			IF rising_edge( clk ) THEN
			
				IF ( reset = '1' ) THEN			
					lfsr <= SEED ;
					
					targetreg     <= "0000" ;
					startdigitreg <= "0000" ;
					
					targetlatch      <= "0000" ;
					startdigitlatch  <= "0000" ;
				ELSIF ( latch = '1' ) THEN
					targetlatch     <= targetreg ;
					startdigitlatch <= startdigitreg ;
				ELSE
				
				-- using an XNOR LFSR to allow "0000" value, so "1111" becomes the invalid value to check for instead
					IF ( lfsr = "1111111111111111" ) THEN
						lfsr <= SEED ;
				-- complements output to turn it into an XNOR LFSR
					ELSE
						lfsr <= lfsr( 14 downto 0 ) & NOT( lfsr(15) XOR lfsr(13) XOR lfsr(12) XOR lfsr(10) ) ;
					END IF ;
					
					IF ( unsigned( lfsr( 3 downto 0 ) ) <=  9 ) THEN
						targetreg <= lfsr( 3 downto 0 ) ;
					END IF ;
					
					IF ( unsigned( lfsr( 7 downto 4 )  ) <= 9 ) THEN
						startdigitreg <= lfsr( 7 downto 4 ) ;
					END IF ;
					
				END IF ;
				
			END IF ;
		END PROCESS ;

-- connect signals to output	
	target     <= targetlatch ;
	startdigit <= startdigitlatch ;

END Behavior ;