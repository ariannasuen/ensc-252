-- File: tb_MainFSM.vhd
-- Group: 40
-- Author(s): Vijeta Dhalla, Arianna Suen
-- Purpose: test tb_MainFSM
-- Responsibility: Arianna Suen
-- Adapted material: Lab 2 "tb_OddThing.vhd"


LIBRARY ieee;
USE ieee.std_logic_1164.all;

ENTITY tb_MainFSM IS
END tb_MainFSM ;

ARCHITECTURE test OF tb_MainFSM IS

    COMPONENT MainFSM IS
        PORT    ( clk          : IN  STD_LOGIC ;
                  reset        : IN  STD_LOGIC ;
                  clear        : IN  STD_LOGIC ;
                  stop         : IN  STD_LOGIC ;
                  confirm      : IN  STD_LOGIC ;
                  validspeed   : IN  STD_LOGIC ;
                  invalidspeed : OUT STD_LOGIC ;
                  holdend      : IN  STD_LOGIC ;
                  holdenable   : OUT STD_LOGIC ;
                  holdclear    : OUT STD_LOGIC ;
                  latch        : OUT STD_LOGIC ;
                  sequenceload : OUT STD_LOGIC ;
                  sequencerun  : OUT STD_LOGIC ;
                  P1stop       : OUT STD_LOGIC ;
                  P2stop       : OUT STD_LOGIC ;
                  P1clear      : OUT STD_LOGIC ;
                  P2clear      : OUT STD_LOGIC ;
                  comparee     : OUT STD_LOGIC ;
                  statecode    : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  activeplayer : OUT STD_LOGIC ) ;
    END COMPONENT ;

    -- Types
    TYPE states_t IS ARRAY( 0 TO 9 ) OF STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

    -- Constants
    CONSTANT PERIOD : TIME := 20 ns ;

    -- Binary lookup tables
    CONSTANT states : states_t := ("0000", "0001", "0011", "0010", "0110", "0111", "0101", "0100", "1100", "1101") ;

    -- Signals
    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset      : STD_LOGIC := '1' ;
    SIGNAL clear      : STD_LOGIC := '0' ;
    SIGNAL stop       : STD_LOGIC := '0' ;
    SIGNAL confirm    : STD_LOGIC := '0' ;
    SIGNAL valid      : STD_LOGIC := '0' ;
    SIGNAL holdend    : STD_LOGIC := '0' ;
    SIGNAL rejectsig     : STD_LOGIC ;
    SIGNAL holdenable : STD_LOGIC ;
    SIGNAL holdclear  : STD_LOGIC ;
    SIGNAL latch_en   : STD_LOGIC ;
    SIGNAL load       : STD_LOGIC ;
    SIGNAL run_en     : STD_LOGIC ;
    SIGNAL p1stop     : STD_LOGIC ;
    SIGNAL p2stop     : STD_LOGIC ;
    SIGNAL p1clear    : STD_LOGIC ;
    SIGNAL p2clear    : STD_LOGIC ;
    SIGNAL cmp        : STD_LOGIC ;
    SIGNAL player     : STD_LOGIC ;
    SIGNAL code       : STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;

BEGIN

    clk <= NOT clk AFTER PERIOD / 2 WHEN NOT finished ELSE '0' ;

    dut : MainFSM
        PORT MAP    ( clk          => clk,
                      reset        => reset,
                      clear        => clear,
                      stop         => stop,
                      confirm      => confirm,
                      validspeed   => valid,
                      invalidspeed => rejectsig,
                      holdend      => holdend,
                      holdenable   => holdenable,
                      holdclear    => holdclear,
                      latch        => latch_en,
                      sequenceload => load,
                      sequencerun  => run_en,
                      P1stop       => p1stop,
                      P2stop       => p2stop,
                      P1clear      => p1clear,
                      P2clear      => p2clear,
                      comparee      => cmp,
                      statecode    => code,
                      activeplayer => player ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE last_state, expected_state : NATURAL ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

        -- Start with invalid speed confirmation.
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        reset <= '0' ;
        valid <= '0' ;
        confirm <= '1' ;
        WAIT FOR 1 ns ;
        passed := rejectsig = '1' AND latch_en = '0' ;
        ASSERT passed REPORT "Invalid speed must be rejected" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0000" AND rejectsig = '0' ;
        ASSERT passed REPORT "Invalid confirm changed state or repeated" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        -- 0: complete game. 1..10: hard reset from every state.
        -- 11..20: soft reset from every state. 21..24: simultaneous events.
        FOR scenario IN 0 TO 24 LOOP
            reset <= '1' ;
            clear <= '0' ;
            stop <= '0' ;
            confirm <= '0' ;
            holdend <= '0' ;
            valid <= '1' ;
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            passed := code = "0000" AND p1clear = '1' AND p2clear = '1' AND
                      latch_en = '0' AND p1stop = '0' AND p2stop = '0' ;
            ASSERT passed REPORT "Reset state or strobes" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            reset <= '0' ;
            WAIT FOR 1 ns ;

            CASE scenario IS
                WHEN 0 =>
                    last_state := 9 ;
                WHEN 1 TO 10 =>
                    last_state := scenario - 1 ;
                WHEN 11 TO 20 =>
                    last_state := scenario - 11 ;
                WHEN 21 =>
                    last_state := 4 ;
                WHEN 22 =>
                    last_state := 7 ;
                WHEN 23 =>
                    last_state := 5 ;
                WHEN OTHERS =>
                    last_state := 8 ;
            END CASE ;

            -- Walk through the FSM up to the selected state.
            FOR s IN 0 TO last_state LOOP
                passed := code = states(s) ;
                ASSERT passed REPORT "Unexpected FSM state " & INTEGER'IMAGE(s) SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF s = 1 OR s = 2 OR s = 5 OR s = 8 THEN
                    passed := holdenable = '1' ;
                ELSE
                    passed := holdenable = '0' ;
                END IF ;
                ASSERT passed REPORT "Incorrect hold enable" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF s = 4 OR s = 7 THEN
                    passed := run_en = '1' ;
                ELSE
                    passed := run_en = '0' ;
                END IF ;
                ASSERT passed REPORT "Incorrect sequence enable" SEVERITY ERROR ;
                IF NOT passed THEN
                    errors := errors + 1 ;
                END IF ;
                IF s = 3 OR s = 6 THEN
                    passed := load = '1' ;
                    ASSERT passed REPORT "Ready must load start digit" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
                IF s >= 6 AND s <= 8 THEN
                    passed := player = '1' ;
                    ASSERT passed REPORT "Incorrect P2 indication" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
                IF s = 9 THEN
                    passed := cmp = '1' ;
                    ASSERT passed REPORT "Compare not enabled" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;

                IF s /= 4 AND s /= 7 THEN
                    stop <= '1' ;
                    WAIT FOR 1 ns ;
                    passed := p1stop = '0' AND p2stop = '0' ;
                    ASSERT passed REPORT "Stop accepted outside RUN" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    stop <= '0' ;
                    WAIT FOR 1 ns ;
                    passed := code = states(s) ;
                    ASSERT passed REPORT "Stop changed a non-RUN state" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;

                IF s < last_state THEN
                    CASE s IS
                        WHEN 0 | 3 | 6 =>
                            confirm <= '1' ;
                        WHEN 1 | 2 | 5 | 8 =>
                            holdend <= '1' ;
                        WHEN 4 | 7 =>
                            stop <= '1' ;
                        WHEN OTHERS =>
                            NULL ;
                    END CASE ;
                    WAIT FOR 1 ns ;
                    CASE s IS
                        WHEN 0 =>
                            passed := latch_en = '1' ;
                        WHEN 4 =>
                            passed := p1stop = '1' AND p2stop = '0' ;
                        WHEN 7 =>
                            passed := p1stop = '0' AND p2stop = '1' ;
                        WHEN OTHERS =>
                            passed := TRUE ;
                    END CASE ;
                    ASSERT passed REPORT "Missing round latch or capture strobe" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    passed := holdclear = '1' ;
                    ASSERT passed REPORT "Transition must clear hold timer" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    confirm <= '0' ;
                    holdend <= '0' ;
                    stop <= '0' ;
                    WAIT FOR 1 ns ;
                    passed := latch_en = '0' AND p1stop = '0' AND p2stop = '0' AND holdclear = '0' ;
                    ASSERT passed REPORT "Strobes must end after event" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                END IF ;
            END LOOP ;

            -- Apply reset/new-round/simultaneous inputs in selected state.
            CASE scenario IS
                WHEN 0 =>
                    clear <= '1' ;
                    WAIT UNTIL clk = '1' ;
                    WAIT FOR 1 ns ;
                    clear <= '0' ;
                    passed := code = "1101" ;
                    ASSERT passed REPORT "Soft reset changed comparison" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                    confirm <= '1' ;
                    expected_state := 0 ;
                WHEN 1 TO 10 =>
                    reset <= '1' ;
                    expected_state := 0 ;
                WHEN 11 TO 20 =>
                    clear <= '1' ;
                    IF last_state >= 3 AND last_state <= 5 THEN
                        expected_state := 3 ;
                    ELSIF last_state >= 6 AND last_state <= 8 THEN
                        expected_state := 6 ;
                    ELSE
                        expected_state := last_state ;
                    END IF ;
                WHEN 21 | 22 =>
                    clear <= '1' ;
                    stop <= '1' ;
                    expected_state := last_state - 1 ;
                    WAIT FOR 1 ns ;
                    passed := p1stop = '0' AND p2stop = '0' ;
                    ASSERT passed REPORT "Soft reset must suppress capture" SEVERITY ERROR ;
                    IF NOT passed THEN
                        errors := errors + 1 ;
                    END IF ;
                WHEN 23 =>
                    clear <= '1' ;
                    holdend <= '1' ;
                    expected_state := 3 ;
                WHEN OTHERS =>
                    clear <= '1' ;
                    reset <= '1' ;
                    expected_state := 0 ;
            END CASE ;
            WAIT UNTIL clk = '1' ;
            WAIT FOR 1 ns ;
            clear <= '0' ;
            stop <= '0' ;
            confirm <= '0' ;
            holdend <= '0' ;
            WAIT FOR 1 ns ;
            passed := code = states(expected_state) ;
            ASSERT passed REPORT "Reset or new-round state, scenario " & INTEGER'IMAGE(scenario) SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
            IF expected_state = 0 THEN
                passed := p1clear = '1' AND p2clear = '1' ;
            ELSIF expected_state = 3 AND scenario >= 11 THEN
                passed := p1clear = '1' AND p2clear = '0' ;
            ELSIF expected_state = 6 AND scenario >= 11 THEN
                passed := p1clear = '0' AND p2clear = '1' ;
            ELSE
                passed := TRUE ;
            END IF ;
            ASSERT passed REPORT "Result clear signals incorrect" SEVERITY ERROR ;
            IF NOT passed THEN
                errors := errors + 1 ;
            END IF ;
        END LOOP ;
        REPORT "Illegal state injection requires simulator force; see README" SEVERITY WARNING ;
        IF errors = 0 THEN
            REPORT "tb_MainFSM: PASS" SEVERITY NOTE ;
        ELSE
            REPORT "tb_MainFSM: FAIL" SEVERITY ERROR ;
        END IF ;
        finished <= TRUE ;
        WAIT ;
    END PROCESS ;
END test ;
