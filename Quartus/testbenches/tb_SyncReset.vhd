-- File: tb_SyncReset.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test SyncReset
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"

LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_SyncReset IS
END tb_SyncReset ;

ARCHITECTURE test OF tb_SyncReset IS

    COMPONENT SyncReset IS
        GENERIC ( ACTIVELOW : BOOLEAN := TRUE ) ;
        PORT    ( clk    : IN  STD_LOGIC ;
                  rawrst : IN  STD_LOGIC ;
                  reset  : OUT STD_LOGIC ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL rawrst : STD_LOGIC := '1' ;
    SIGNAL rst    : STD_LOGIC ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    DUT : SyncReset GENERIC MAP ( ACTIVELOW => TRUE )
                    PORT MAP    ( clk    => clk,
                                  rawrst => rawrst,
                                  reset  => rst ) ;

    stimulus : PROCESS

    BEGIN

 -- test 1: initial reset
    -- automatic reset when turned on
        WAIT FOR 1 ns ;

        ASSERT rst = '1'
            REPORT "Power-up reset must assert" SEVERITY FAILURE ;


-- test 2: reset syncc
    -- reset is only released after 2 rising edges ( for the 2 FFs )
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '1'
            REPORT "Reset released on first clock" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '0'
            REPORT "Reset not released on second clock" SEVERITY FAILURE ;


-- test 3: async reset
    -- whenever reset is pressed, it is recevied w/o waiting for clock edge
        WAIT FOR 3 ns ;
        rawrst <= '0' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '1'
            REPORT "Reset did not assert asynchronously" SEVERITY FAILURE ;


-- test 4: reset button bounce
    -- brief release, then press, does not release reset
        rawrst <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '1'
            REPORT "Reset released too early" SEVERITY FAILURE ;

        rawrst <= '0' ;
        WAIT FOR 2 ns ;

        ASSERT rst = '1'
            REPORT "Bounce must not release reset" SEVERITY FAILURE ;


-- test 5: stable release after bounce
    -- after bounce, FFs restart process
        rawrst <= '1' ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '1'
            REPORT "Bounce did not restart synchronizer" SEVERITY FAILURE ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;

        ASSERT rst = '0'
            REPORT "Reset not released after two stable clocks" SEVERITY FAILURE ;

        REPORT "tb_SyncReset: PASS" SEVERITY NOTE ;

        finished <= TRUE ;
        WAIT ;

    END PROCESS ;

END test ;
