-- File: ClockSpeed.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: to select between easy, medium, and hard clock speeds
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: from PreScale.vhd used in Lab7

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

ENTITY ClockSpeed IS
	GENERIC ( N      : INTEGER := 27 ;   -- must be greater than easy
				 easy   : INTEGER := 24 ;   -- ~ 0.70 s
				 medium : INTEGER := 23 ;   -- ~ 0.34 s
				 hard   : INTEGER := 22 ) ; -- ~ 0.17 s
	PORT    ( clk         : IN  STD_LOGIC ;                    -- uses main FPGA clock
			    reset       : IN  STD_LOGIC ;        				  -- hard reset
			    enable      : IN  STD_LOGIC ;                    -- enables speed during player turn
				 speedselect : IN  STD_LOGIC_VECTOR(2 DOWNTO 0) ; -- later connects to SW[2..0]
			    speed       : OUT STD_LOGIC ) ;
END ClockSpeed;

ARCHITECTURE Behavior OF ClockSpeed IS

-- N-bit register
	SIGNAL count_reg   : unsigned( N-1 downto 0 ) := ( others => '0' );
	SIGNAL countsize   : INTEGER RANGE 0 TO N-1 := medium; -- initialized at medium speed

BEGIN
	 -- implements one-hot encoding
		-- "001" = easy
		-- "010" = medium
		-- "100" = hard
    PROCESS ( speedselect )
    BEGIN
        CASE speedselect IS
            WHEN "001" =>
                countsize <= easy ;
            WHEN "010" =>
                countsize <= medium ;
            WHEN "100" =>
                countsize <= hard ;
            WHEN OTHERS =>
                countsize <= medium ; -- invalid inputs are registered as medium difficulty
        END CASE;
    END PROCESS;

-- priority: hardreset > enable
	-- no clear bc clear is ignored during speedselect
		-- counter runs when enable = '1'
		-- counter clears when enable = '0' or reset = '1'
    PROCESS ( clk )
    BEGIN
        IF rising_edge( clk ) THEN
            IF ( reset = '1' OR enable = '0' ) THEN
                count_reg <= (OTHERS => '0');
            ELSIF enable = '1' THEN
                count_reg <= count_reg + 1;
            END IF;
        END IF;
    END PROCESS;

-- connect signal to output
    speed <= count_reg( countsize );
	
END Behavior ;
