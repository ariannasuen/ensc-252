-- File: tb_SyncInput.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test SyncInput.vhd
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_SyncInput IS
END tb_SyncInput ;

ARCHITECTURE test OF tb_SyncInput IS

    COMPONENT SyncInput IS
        GENERIC ( ACTIVELOW      : BOOLEAN  := TRUE ;
                  DEBOUNCECYCLES : POSITIVE := 500_000 ) ;
        PORT    ( clk        : IN  STD_LOGIC ;
                  reset      : IN  STD_LOGIC ;
                  rawinput   : IN  STD_LOGIC ;
                  cleaninput : OUT STD_LOGIC ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;
    CONSTANT STABLETIME : TIME := 8 * PERIOD ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset      : STD_LOGIC := '1' ;
    SIGNAL pressed    : STD_LOGIC := '0' ;
    SIGNAL rawlow     : STD_LOGIC ;
    SIGNAL pulse_low  : STD_LOGIC ;
    SIGNAL pulse_high : STD_LOGIC ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    rawlow <= NOT pressed ;

    LowDUT : SyncInput GENERIC MAP ( ACTIVELOW      => TRUE,
                                     DEBOUNCECYCLES => 4 )
                       PORT MAP    (  clk        => clk,
                                      reset      => reset,
                                      rawinput   => rawlow,
                                      cleaninput => pulse_low ) ;

    HighDUT : SyncInput GENERIC MAP ( ACTIVELOW      => FALSE,
                                      DEBOUNCECYCLES => 4 )
                        PORT MAP    ( clk        => clk,
                                      reset      => reset,
                                      rawinput   => pressed,
                                      cleaninput => pulse_high ) ;

    stimulus : PROCESS

    BEGIN

-- test 1: starting reset
    -- all outputs should be '0'

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Reset must clear outputs" SEVERITY FAILURE ;

        reset <= '0' ;
        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Released button generated pulse" SEVERITY FAILURE ;


-- test 2: clean press
    -- after press, pulse should be generated on 3rd clock bc of synchronizing FFs
        pressed <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Pulse generated on first clock" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Pulse generated on second clock" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '1' AND pulse_high = '1'
            REPORT "Pulse missing on third clock" SEVERITY FAILURE ;


-- test 3: single press
    -- after a long hold of a button, should still register as a single clock pulse
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Pulse wider than one clock" SEVERITY FAILURE ;

        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Held button generated another pulse" SEVERITY FAILURE ;


-- test 4: short release ( bounce protection )
    -- for a short release, input doesn't return to ARMED until debcount is complete
        pressed <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        pressed <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Short release incorrectly rearmed input" SEVERITY FAILURE ;

        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Repeated press generated pulse" SEVERITY FAILURE ;


-- test 5: stable release
    -- state returns to ARMED
        pressed <= '0' ;
        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Release generated pulse" SEVERITY FAILURE ;

        pressed <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '1' AND pulse_high = '1'
            REPORT "New press not accepted" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "New pulse wider than one clock" SEVERITY FAILURE ;


-- test 6: button bounce
    -- button press = one clock pulse, shold not have more pulses afterwards
        pressed <= '0' ;
        WAIT FOR STABLETIME ;

        pressed <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        pressed <= '0' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        pressed <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '1' AND pulse_high = '1'
            REPORT "Bouncing press not detected" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Bounce pulse wider than one clock" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Bounce generated second pulse" SEVERITY FAILURE ;

        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Bounce generated extra pulse" SEVERITY FAILURE ;


-- test 7: priority: reset > other buttons
    -- if reset is pressed, it clears other outputs regardless of button press
        reset <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Reset did not clear outputs" SEVERITY FAILURE ;

        reset <= '0' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Held button generated pulse after reset" SEVERITY FAILURE ;

        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Input rearmed without release" SEVERITY FAILURE ;


--test 8: input after reset
    -- after reset is released, then allows new button presses
        pressed <= '0' ;
        WAIT FOR STABLETIME ;

        pressed <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '1' AND pulse_high = '1'
            REPORT "Press after reset not accepted" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Pulse wider than one clock after reset" SEVERITY FAILURE ;

        pressed <= '0' ;
        WAIT FOR STABLETIME ;

        ASSERT pulse_low = '0' AND pulse_high = '0'
            REPORT "Final release generated pulse" SEVERITY FAILURE ;


        REPORT "tb_SyncInput: PASS" SEVERITY NOTE ;

        finished <= TRUE ;
        WAIT ;

    END PROCESS ;

END test ;
