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

    -- Types
    TYPE binary4_table IS ARRAY ( 0 TO 15 ) OF STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;
    CONSTANT seed   : STD_LOGIC_VECTOR( 15 DOWNTO 0 ) := x"ACE1" ;

    -- Binary lookup tables
    CONSTANT binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111") ;

    -- Signals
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

    dut : TargetLFSR
        GENERIC MAP ( SEED => seed )
        PORT MAP    ( clk        => clk,
                      reset      => reset,
                      latch      => latch_en,
                      target     => target,
                      startdigit => startdigit ) ;

    -- XNOR locks at all ones, not all zeros. Test an invalid seed separately.

    bad_seed : TargetLFSR
        GENERIC MAP ( SEED => "1111111111111111" )
        PORT MAP    ( clk        => clk,
                      reset      => reset,
                      latch      => latch_en,
                      target     => badtarget,
                      startdigit => badstart ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        TYPE hist_t IS ARRAY( 1 TO 1000 ) OF STD_LOGIC_VECTOR( 7 DOWNTO 0 ) ;
        TYPE seen_t IS ARRAY( 0 TO 9 ) OF BOOLEAN ;
        VARIABLE history   : hist_t ;
        VARIABLE seen      : seen_t := (OTHERS => FALSE) ;
        VARIABLE model     : STD_LOGIC_VECTOR( 15 DOWNTO 0 ) ;
        VARIABLE tr, sr, oldt, olds : NATURAL ;
        VARIABLE recovered : BOOLEAN := FALSE ;
        VARIABLE passed    : BOOLEAN ;

    BEGIN

        FOR pass IN 1 TO 2 LOOP
            reset <= '1' ;
            latch_en <= '0' ;
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            reset <= '0' ;
            passed := target = "0000" AND startdigit = "0000" ;
            ASSERT passed REPORT "Reset clears outputs" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            model := seed ;
            tr := 0 ;
            sr := 0 ;
            oldt := 0 ;
            olds := 0 ;
            FOR j IN 1 TO 1000 LOOP
                FOR k IN 1 TO 3 LOOP
                    -- Advance model
                    FOR digit_index IN 0 TO 9 LOOP
                        IF model( 3 DOWNTO 0 ) = binary4(digit_index) THEN
                            tr := digit_index ;
                        END IF ;
                        IF model( 7 DOWNTO 4 ) = binary4(digit_index) THEN
                            sr := digit_index ;
                        END IF ;
                    END LOOP ;
                    IF model = x"FFFF" THEN
                        model := seed ;
                    ELSE
                        model := model( 14 DOWNTO 0 ) & NOT(model(15) XOR model(13) XOR model(12) XOR model(10)) ;
                    END IF ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    passed := target = binary4(oldt) AND startdigit = binary4(olds) ;
                    ASSERT passed REPORT "Outputs changed without latch" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END LOOP ;
                latch_en <= '1' ;
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                latch_en <= '0' ;
                passed := target = binary4(tr) AND startdigit = binary4(sr) ;
                ASSERT passed REPORT "XNOR reference mismatch" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                oldt := tr ;
                olds := sr ;
                seen(tr) := TRUE ;
                IF pass = 1 THEN
                    history(j) := target & startdigit ;
                ELSE
                    passed := history(j) = target & startdigit ;
                    ASSERT passed REPORT "Reset replay mismatch" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
                IF badtarget /= "0000" OR badstart /= "0000" THEN
                    recovered := TRUE ;
                END IF ;
            END LOOP ;
        END LOOP ;
        FOR i IN 0 TO 9 LOOP
            passed := seen(i) ;
            ASSERT passed REPORT "Target missing: " & INTEGER'IMAGE(i) SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        passed := recovered ;
        ASSERT passed REPORT "All-ones seed does not recover to useful output (known RTL limitation)" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        -- Model period test, with output comparisons on periodic latch cycles.
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        reset <= '0' ;
        model := seed ;
        tr := 0 ;
        sr := 0 ;
        FOR j IN 1 TO 65535 LOOP
            -- Advance model
            FOR digit_index IN 0 TO 9 LOOP
                IF model( 3 DOWNTO 0 ) = binary4(digit_index) THEN
                    tr := digit_index ;
                END IF ;
                IF model( 7 DOWNTO 4 ) = binary4(digit_index) THEN
                    sr := digit_index ;
                END IF ;
            END LOOP ;
            IF model = x"FFFF" THEN
                model := seed ;
            ELSE
                model := model( 14 DOWNTO 0 ) & NOT(model(15) XOR model(13) XOR model(12) XOR model(10)) ;
            END IF ;
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := model /= x"FFFF" ;
            ASSERT passed REPORT "Reference entered XNOR lock state" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF j MOD 64 = 0 OR j = 65535 THEN
                latch_en <= '1' ;
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                latch_en <= '0' ;
                passed := target = binary4(tr) AND startdigit = binary4(sr) ;
                ASSERT passed REPORT "Long-run output mismatch" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
            END IF ;
        END LOOP ;
        passed := model = seed ;
        ASSERT passed REPORT "Reference period must be 65535 advances" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        IF errors = 0 THEN
            REPORT "tb_TargetLFSR: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_TargetLFSR: FAIL, " & INTEGER'IMAGE(errors) & " checks failed" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
