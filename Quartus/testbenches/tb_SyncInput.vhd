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

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

    -- Signals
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

    low_dut : SyncInput
        GENERIC MAP ( ACTIVELOW      => TRUE,
                      DEBOUNCECYCLES => 4 )
        PORT MAP    ( clk        => clk,
                      reset      => reset,
                      rawinput   => rawlow,
                      cleaninput => pulse_low ) ;

    high_dut : SyncInput
        GENERIC MAP ( ACTIVELOW      => FALSE,
                      DEBOUNCECYCLES => 4 )
        PORT MAP    ( clk        => clk,
                      reset      => reset,
                      rawinput   => pressed,
                      cleaninput => pulse_high ) ;

    stimulus : PROCESS

        VARIABLE errors         : NATURAL := 0 ;
        VARIABLE pulse_count, expected_count, sample_clocks : NATURAL ;
        VARIABLE previous       : STD_LOGIC := '0' ;
        VARIABLE raw_press_time : TIME ;
        VARIABLE passed         : BOOLEAN ;

    BEGIN

        WAIT FOR 41 ns ;
        reset <= '0' ;

        -- Each case sets up the next button action and expected pulse count.
        -- The same checks run for both active-low and active-high instances.
        FOR scenario IN 1 TO 19 LOOP
            expected_count := 0 ;
            CASE scenario IS
                WHEN 1 =>
                    -- Initial release, arm the input
                    sample_clocks := 8 ;
                WHEN 2 =>
                    -- Clean press, first two synchronizer clocks
                    pressed <= '1' ;
                    raw_press_time := NOW ;
                    sample_clocks := 2 ;
                WHEN 3 =>
                    -- Pulse on third sampled clock
                    sample_clocks := 1 ;
                    expected_count := 1 ;
                WHEN 4 =>
                    -- Long hold, no repeated pulses
                    sample_clocks := 12 ;
                WHEN 5 =>
                    -- Release too briefly
                    pressed <= '0' ;
                    sample_clocks := 1 ;
                WHEN 6 =>
                    -- Press again before rearming
                    pressed <= '1' ;
                    sample_clocks := 8 ;
                WHEN 7 =>
                    -- Stable release
                    pressed <= '0' ;
                    sample_clocks := 8 ;
                WHEN 8 =>
                    -- New press accepted
                    pressed <= '1' ;
                    sample_clocks := 8 ;
                    expected_count := 1 ;
                WHEN 9 =>
                    -- Release for bounce test
                    pressed <= '0' ;
                    sample_clocks := 8 ;
                WHEN 10 =>
                    -- First bouncing edge
                    pressed <= '1' ;
                    sample_clocks := 1 ;
                WHEN 11 =>
                    -- Bounce low for one clock
                    pressed <= '0' ;
                    sample_clocks := 1 ;
                WHEN 12 =>
                    -- Final press, one pulse total
                    pressed <= '1' ;
                    sample_clocks := 10 ;
                    expected_count := 1 ;
                WHEN 13 =>
                    -- Stable release for edge-alignment test
                    pressed <= '0' ;
                    sample_clocks := 8 ;
                WHEN 14 =>
                    -- Raw edge exactly on a clock edge
                    WAIT UNTIL clk = '1' ;
                    pressed <= '1' ;
                    sample_clocks := 8 ;
                    expected_count := 1 ;
                WHEN 15 =>
                    -- Reset while still held
                    reset <= '1' ;
                    sample_clocks := 2 ;
                WHEN 16 =>
                    -- Release reset, not button
                    reset <= '0' ;
                    sample_clocks := 12 ;
                WHEN 17 =>
                    -- Release button and rearm
                    pressed <= '0' ;
                    sample_clocks := 8 ;
                WHEN 18 =>
                    -- Press after reset
                    pressed <= '1' ;
                    sample_clocks := 8 ;
                    expected_count := 1 ;
                WHEN OTHERS =>
                    -- Final release
                    pressed <= '0' ;
                    sample_clocks := 8 ;
            END CASE ;

            pulse_count := 0 ;
            FOR sample IN 1 TO sample_clocks LOOP
                WAIT UNTIL clk = '1' ;
                WAIT FOR 1 ns ;
                passed := pulse_low = pulse_high AND
                          (pulse_low = '0' OR pulse_low = '1') ;
                ASSERT passed REPORT "Polarity mismatch or unknown pulse" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;

                passed := NOT (previous = '1' AND pulse_low = '1') ;
                ASSERT passed REPORT "Pulse wider than one clock" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF pulse_low = '1' THEN
                    pulse_count := pulse_count + 1 ;
                END IF ;
                previous := pulse_low ;
            END LOOP ;
            passed := pulse_count = expected_count ;
            ASSERT passed REPORT "Unexpected pulse count, scenario " & INTEGER'IMAGE(scenario) SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF scenario = 3 THEN
                REPORT "Raw press to sampled pulse: " & TIME'IMAGE(NOW - raw_press_time) SEVERITY NOTE ;
            END IF ;
        END LOOP ;
        IF errors = 0 THEN
            REPORT "tb_SyncInput: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_SyncInput: FAIL" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
