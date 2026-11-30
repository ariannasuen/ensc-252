-- File: tb_SelectSpeed.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test SelectSpeed
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_SelectSpeed IS
END tb_SelectSpeed ;

ARCHITECTURE test OF tb_SelectSpeed IS

    COMPONENT SelectSpeed IS
        GENERIC ( STABLECYCLES : POSITIVE := 500_000 ) ;
        PORT    ( clk          : IN  STD_LOGIC ;
                  reset        : IN  STD_LOGIC ;
                  speedselect  : IN  STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
                  latch        : IN  STD_LOGIC ;
                  validspeed   : OUT STD_LOGIC ;
                  invalidspeed : OUT STD_LOGIC ;
                  syncspeed    : OUT STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
                  speedlatch   : OUT STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;
    CONSTANT STABLETIME : TIME := 9 * PERIOD ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset    : STD_LOGIC := '1' ;
    SIGNAL sw       : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) := "000" ;
    SIGNAL latch_en : STD_LOGIC := '0' ;
    SIGNAL valid    : STD_LOGIC ;
    SIGNAL invalid  : STD_LOGIC ;
    SIGNAL live     : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
    SIGNAL saved    : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    DUT : SelectSpeed GENERIC MAP ( STABLECYCLES => 4 )
                      PORT MAP    ( clk          => clk,
                                    reset        => reset,
                                    speedselect  => sw,
                                    latch        => latch_en,
                                    validspeed   => valid,
                                    invalidspeed => invalid,
                                    syncspeed    => live,
                                    speedlatch   => saved ) ;

    stimulus : PROCESS

    BEGIN

-- test 1: hard reset
    -- default saved speed is easy
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        ASSERT saved = "001"
            REPORT "Reset default must be easy" SEVERITY FAILURE ;
       
        reset <= '0' ;


-- test 2: speed selection - easy
    -- "001" should be valid and latched
        sw <= "001" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '1' AND invalid = '0' AND live = "001"
            REPORT "Easy speed rejected" SEVERITY FAILURE ;

        latch_en <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        latch_en <= '0' ;

        ASSERT saved = "001"
            REPORT "Easy speed not latched" SEVERITY FAILURE ;


-- test 3: speed selection - medium
    -- "010" should be valid and latched
        sw <= "010" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '1' AND invalid = '0' AND live = "010"
            REPORT "Medium speed rejected" SEVERITY FAILURE ;

        latch_en <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        latch_en <= '0' ;

        ASSERT saved = "010"
            REPORT "Medium speed not latched" SEVERITY FAILURE ;


-- test 4: speed selection - hard
    -- "100" should be valid and latched
        sw <= "100" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '1' AND invalid = '0' AND live = "100"
            REPORT "Hard speed rejected" SEVERITY FAILURE ;

        latch_en <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        latch_en <= '0' ;

        ASSERT saved = "100"
            REPORT "Hard speed not latched" SEVERITY FAILURE ;


-- test 5: no selection
    -- "000" should be invalid and not latched
        sw <= "000" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '0' AND invalid = '1'
            REPORT "Code 000 must be invalid" SEVERITY FAILURE ;

        latch_en <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        latch_en <= '0' ;

        ASSERT saved = "100"
            REPORT "Invalid selection changed saved speed" SEVERITY FAILURE ;


-- test 6: multiple speeds selected
    -- all should result in invalid
    -- when latch is enabled, none should be latched
        sw <= "011" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '0' AND invalid = '1'
            REPORT "Code 011 must be invalid" SEVERITY FAILURE ;

        sw <= "101" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '0' AND invalid = '1'
            REPORT "Code 101 must be invalid" SEVERITY FAILURE ;

        sw <= "110" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '0' AND invalid = '1'
            REPORT "Code 110 must be invalid" SEVERITY FAILURE ;

        sw <= "111" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '0' AND invalid = '1'
            REPORT "Code 111 must be invalid" SEVERITY FAILURE ;

        latch_en <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        latch_en <= '0' ;

        ASSERT saved = "100"
            REPORT "Invalid selection changed saved speed" SEVERITY FAILURE ;


-- test 7: temporary invalid input
    -- if user switches speed selection, temporary invalid should not be read
        sw <= "001" ;
        WAIT FOR STABLETIME ;

        ASSERT valid = '1' AND live = "001"
            REPORT "Easy speed not synchronized" SEVERITY FAILURE ;

        sw <= "011" ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        sw <= "010" ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT invalid = '0'
            REPORT "Temporary invalid input was accepted" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT invalid = '0'
            REPORT "Temporary invalid input was accepted" SEVERITY FAILURE ;

        WAIT FOR STABLETIME ;

        ASSERT valid = '1' AND invalid = '0' AND live = "010"
            REPORT "Stable medium speed not accepted" SEVERITY FAILURE ;


-- test 8: latch functionality
    -- changing speed inputs without affecting latch will not change saved speed

        ASSERT saved = "100"
            REPORT "Saved speed changed without latch" SEVERITY FAILURE ;


-- test 9: reset restart
    -- saved speed is back to easy ( "001" )
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT saved = "001"
            REPORT "Reset did not restore easy speed" SEVERITY FAILURE ;


        REPORT "tb_SelectSpeed: PASS" SEVERITY NOTE ;

        finished <= TRUE ;
        WAIT ;

    END PROCESS ;

END test ;
