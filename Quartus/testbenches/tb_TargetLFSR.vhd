-- File: tb_TargetLFSR.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test TargetLFSR
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_TargetLFSR IS
END tb_TargetLFSR ;

ARCHITECTURE test OF tb_TargetLFSR IS

    COMPONENT TargetLFSR IS
        GENERIC ( SEED : STD_LOGIC_VECTOR( 15 DOWNTO 0 ) := "1010110011100001" ) ;
        PORT    ( clk        : IN  STD_LOGIC ;
                  reset      : IN  STD_LOGIC ;
                  latch      : IN  STD_LOGIC ;
                  target     : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  startdigit : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;
    CONSTANT seed   : STD_LOGIC_VECTOR( 15 DOWNTO 0 ) := x"ACE1" ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset      : STD_LOGIC := '1' ;
    SIGNAL latch_en   : STD_LOGIC := '0' ;
    SIGNAL target     : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
    SIGNAL startdigit : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
    SIGNAL badtarget  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
    SIGNAL badstart   : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

   DUT : TargetLFSR GENERIC MAP ( SEED => seed )
                    PORT MAP    ( clk        => clk,
                                  reset      => reset,
                                  latch      => latch_en,
                                  target     => target,
                                  startdigit => startdigit ) ;

   badSEED: TargetLFSR GENERIC MAP ( SEED => "1111111111111111" )
                       PORT MAP    ( clk        => clk,
                                     reset      => reset,
                                     latch      => latch_en,
                                     target     => badtarget,
                                     startdigit => badstart ) ;

    stimulus : PROCESS

        VARIABLE first_target : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
        VARIABLE first_start  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
        VARIABLE next_target  : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
        VARIABLE next_start   : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

    BEGIN

-- test 1: intial reset
    -- all values should be empty/0 when program starts
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = "0000" AND startdigit = "0000"
            REPORT "Reset must clear outputs" SEVERITY FAILURE ;

        reset <= '0' ;


-- test 2: latch functionality - no latch
    -- output doesn't change w/o latch, even as lfsr changes
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = "0000" AND startdigit = "0000"
            REPORT "Outputs changed without latch" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = "0000" AND startdigit = "0000"
            REPORT "Outputs changed without latch" SEVERITY FAILURE ;


-- test 3: latch functionality - 1st latch
    -- capture should be inside decimal range

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '0' ;

        ASSERT target <= "1001" AND startdigit <= "1001"
            REPORT "Latched digit outside decimal range" SEVERITY FAILURE ;

        ASSERT target = "0111" AND startdigit = "1000"
            REPORT "First LFSR output mismatch" SEVERITY FAILURE ;

        first_target := target ;
        first_start  := startdigit ;

-- test 4: latch functionality - change after latch
    -- digits will not change  until unlatched
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = first_target AND startdigit = first_start
            REPORT "Latched outputs changed" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = first_target AND startdigit = first_start
            REPORT "Latched outputs changed" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = first_target AND startdigit = first_start
            REPORT "Latched outputs changed" SEVERITY FAILURE ;


-- test 5: latch functionality - 2nd latch
    -- should capture different pair of decimal digits
        latch_en <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '0' ;

        ASSERT target <= "1001" AND startdigit <= "1001"
            REPORT "Second latched digit outside decimal range" SEVERITY FAILURE ;

        ASSERT target /= first_target OR startdigit /= first_start
            REPORT "Expected different digits on second latch" SEVERITY FAILURE ;

        next_target := target ;
        next_start  := startdigit ;


-- test 6: priority: reset > latch
    -- if reset = '1', then target and startdigit = "0000" even if latched

        reset <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT target = "0000" AND startdigit = "0000"
            REPORT "Reset did not clear latched outputs" SEVERITY FAILURE ;

        reset <= '0' ;


-- test 7: start after reset
    -- if on same clock cycle, should get same values for all

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '0' ;

        ASSERT target = first_target AND startdigit = first_start
            REPORT "First reset replay mismatch" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        latch_en <= '0' ;

        ASSERT target = next_target AND startdigit = next_start
            REPORT "Second reset replay mismatch" SEVERITY FAILURE ;


-- test 8: invalid seed
    -- bc XNOR LFSR, all 1's in the seed should be an invalid value
        ASSERT badtarget <= "1001" AND badstart <= "1001"
            REPORT "Invalid seed produced non-decimal digits" SEVERITY FAILURE ;

        ASSERT badtarget /= "0000" OR badstart /= "0000"
            REPORT "All-ones seed failed to recover" SEVERITY FAILURE ;


        REPORT "tb_TargetLFSR: PASS" SEVERITY NOTE ;

        finished <= TRUE ;
        WAIT ;

    END PROCESS ;

END test ;
