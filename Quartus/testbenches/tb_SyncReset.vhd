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

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL rawrst : STD_LOGIC := '1' ;
    SIGNAL rst    : STD_LOGIC ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : SyncReset
        GENERIC MAP ( ACTIVELOW => TRUE )
        PORT MAP    ( clk    => clk,
                      rawrst => rawrst,
                      reset  => rst ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        WAIT FOR 1 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "Power-up reset must assert without a press" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "Release edge 1" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := rst = '0' ;
        ASSERT passed REPORT "Release edge 2" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT FOR 3 ns ;
        rawrst <= '0' ;
        WAIT FOR 1 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "Asynchronous assertion before next clock" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        rawrst <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "First release clock" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        rawrst <= '0' ;
        WAIT FOR 2 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "Release bounce must not deassert reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        rawrst <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := rst = '1' ;
        ASSERT passed REPORT "Bounce restarts synchronizer" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := rst = '0' ;
        ASSERT passed REPORT "Second stable clock releases reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_SyncReset: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_SyncReset: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
