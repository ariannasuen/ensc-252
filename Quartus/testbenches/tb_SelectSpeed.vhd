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

    -- Types
    TYPE binary3_table IS ARRAY ( 0 TO 7 ) OF STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

    -- Binary lookup tables
    CONSTANT binary3 : binary3_table := (
        "000", "001", "010", "011", "100", "101", "110", "111") ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset : STD_LOGIC := '1' ;

    SIGNAL sw : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) := "000" ;

    SIGNAL latch_en : STD_LOGIC := '0' ;
    SIGNAL valid    : STD_LOGIC ;
    SIGNAL invalid  : STD_LOGIC ;
    SIGNAL live     : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;
    SIGNAL saved    : STD_LOGIC_VECTOR( 2 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : SelectSpeed
        GENERIC MAP ( STABLECYCLES => 4 )
        PORT MAP    ( clk          => clk,
                      reset        => reset,
                      speedselect  => sw,
                      latch        => latch_en,
                      validspeed   => valid,
                      invalidspeed => invalid,
                      syncspeed    => live,
                      speedlatch   => saved ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        FOR clock_cycle IN 1 TO 2 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        reset <= '0' ;
        FOR i IN 0 TO 7 LOOP
            sw <= binary3(i) ;
            FOR clock_cycle IN 1 TO 9 LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
            END LOOP ;
            IF i = 1 OR i = 2 OR i = 4 THEN
                passed := valid = '1' AND invalid = '0' ;
                ASSERT passed REPORT "One-hot code rejected" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                latch_en <= '1' ;
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                latch_en <= '0' ;
                passed := saved = sw ;
                ASSERT passed REPORT "Valid selection not latched" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            ELSE
                passed := valid = '0' AND invalid = '1' ;
                ASSERT passed REPORT "Invalid speed not flagged" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                latch_en <= '1' ;
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                latch_en <= '0' ;
            END IF ;
        END LOOP ;
        passed := saved = "100" ;
        ASSERT passed REPORT "Invalid latch or switch changes altered saved speed" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        sw <= "001" ;
        FOR clock_cycle IN 1 TO 9 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
        END LOOP ;
        sw <= "011" ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        sw <= "010" ;
        FOR i IN 1 TO 9 LOOP
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := invalid = '0' ;
            ASSERT passed REPORT "Transient invalid code was flagged" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        passed := valid = '1' AND live = "010" AND saved = "100" ;
        ASSERT passed REPORT "Stable switch update or latch isolation" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := saved = "001" ;
        ASSERT passed REPORT "Reset default must be easy" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_SelectSpeed: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_SelectSpeed: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
