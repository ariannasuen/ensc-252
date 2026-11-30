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
                  compare      : OUT STD_LOGIC ;
                  statecode    : OUT STD_LOGIC_VECTOR( 3 DOWNTO 0 ) ;
                  activeplayer : OUT STD_LOGIC ) ;
    END COMPONENT ;

    CONSTANT PERIOD : TIME := 20 ns ;

    SIGNAL clk      : STD_LOGIC := '0' ;
    SIGNAL finished : BOOLEAN := FALSE ;

    SIGNAL reset      : STD_LOGIC := '1' ;
    SIGNAL clear      : STD_LOGIC := '0' ;
    SIGNAL stop       : STD_LOGIC := '0' ;
    SIGNAL confirm    : STD_LOGIC := '0' ;
    SIGNAL valid      : STD_LOGIC := '0' ;
    SIGNAL holdend    : STD_LOGIC := '0' ;
    SIGNAL rejectsig  : STD_LOGIC ;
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

	DUT : MainFSM PORT MAP   ( clk          => clk,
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
										compare      => cmp,
										statecode    => code,
										activeplayer => player ) ;

    stimulus : PROCESS

        VARIABLE errors : NATURAL := 0 ;
        VARIABLE passed : BOOLEAN ;

    BEGIN

-- test 1: invalid speed
		 -- confirm = '1' but valid = '0'
		 -- speed should be rejected and not latched
		 -- when confirm = '0', the state remains in SPEEDSELECT, and rejectsig is cleared
        reset <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := code = "0000" AND p1clear = '1' AND p2clear = '1' AND
                  latch_en = '0' AND p1stop = '0' AND p2stop = '0' ;
        ASSERT passed REPORT "Initial reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
		  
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
        ASSERT passed REPORT "Invalid confirmation must not change state" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 2: valid speed and game start
    -- if valid = '1' and ocnfirm = '1', then speed should be latched and display interval are finished
    -- progresses from SPEEDSELECT -> SPEEDDISP -> TARGETDISP -> P1READY
        valid <= '1' ;
        confirm <= '1' ;
        WAIT FOR 1 ns ;
        passed := latch_en = '1' AND holdclear = '1' ;
        ASSERT passed REPORT "Valid speed must latch and clear hold timer" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0001" AND holdenable = '1' AND latch_en = '0' AND holdclear = '0' ;
        ASSERT passed REPORT "First hold state" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        holdend <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        holdend <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0011" AND holdenable = '1' AND run_en = '0' ;
        ASSERT passed REPORT "Second hold state" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        holdend <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        holdend <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0010" AND load = '1' AND run_en = '0' AND holdenable = '0' ;
        ASSERT passed REPORT "Player 1 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 3: stop is ignored before P1's turn
    -- when stop = '1' in P1READY, p1stop and p2stop = '0'
        stop <= '1' ;
        WAIT FOR 1 ns ;
        passed := p1stop = '0' AND p2stop = '0' ;
        ASSERT passed REPORT "Stop must be ignored in ready state" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        stop <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0010" ;
        ASSERT passed REPORT "Stop must not change ready state" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

--test 4: priority: P1clear > P1stop
        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0110" AND run_en = '1' AND holdenable = '0' ;
        ASSERT passed REPORT "Player 1 running" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- clear = '1', so p1stop = '0' and p2stop = '0' even though stop = '1'
        clear <= '1' ;
        stop <= '1' ;
        WAIT FOR 1 ns ;
        passed := p1stop = '0' AND p2stop = '0' ;
        ASSERT passed REPORT "Clear must suppress Player 1 capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        clear <= '0' ;
        stop <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0010" AND p1clear = '1' AND p2clear = '0' AND load = '1' ;
        ASSERT passed REPORT "Soft reset returns Player 1 to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 5: P1RESULT -> P2READY progression
        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0110" AND run_en = '1' ;
        ASSERT passed REPORT "Player 1 restarts" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- if stop = '1' during P1's turn, only p1stop is affected, not p2stop
        stop <= '1' ;
        WAIT FOR 1 ns ;
        passed := p1stop = '1' AND p2stop = '0' AND holdclear = '1' ;
        ASSERT passed REPORT "Only Player 1 result is captured" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        stop <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0111" AND holdenable = '1' AND run_en = '0' AND
                  p1stop = '0' AND p2stop = '0' AND holdclear = '0' ;
        ASSERT passed REPORT "Player 1 result hold" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        holdend <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        holdend <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0101" AND player = '1' AND load = '1' AND run_en = '0' ;
        ASSERT passed REPORT "Player 2 ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 6: priority: P2clear > P2stop
        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0100" AND player = '1' AND run_en = '1' ;
        ASSERT passed REPORT "Player 2 running" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- if clear = '1', p1stop and p2stop = '0' even if stop = '1'
        clear <= '1' ;
        stop <= '1' ;
        WAIT FOR 1 ns ;
        passed := p1stop = '0' AND p2stop = '0' ;
        ASSERT passed REPORT "Clear must suppress Player 2 capture" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        clear <= '0' ;
        stop <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0101" AND p1clear = '0' AND p2clear = '1' AND load = '1' ;
        ASSERT passed REPORT "Soft reset returns Player 2 to ready" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 7: P2RESULT -> COMPARE state progression
        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0100" AND run_en = '1' ;
        ASSERT passed REPORT "Player 2 restarts" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- stop during P2's turn only affected p2stop, not p1stop
        stop <= '1' ;
        WAIT FOR 1 ns ;
        passed := p1stop = '0' AND p2stop = '1' AND holdclear = '1' ;
        ASSERT passed REPORT "Only Player 2 result is captured" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        stop <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "1100" AND player = '1' AND holdenable = '1' AND
                  run_en = '0' AND p1stop = '0' AND p2stop = '0' AND holdclear = '0' ;
        ASSERT passed REPORT "Player 2 result hold" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        holdend <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        holdend <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "1101" AND cmp = '1' AND holdenable = '0' AND run_en = '0' ;
        ASSERT passed REPORT "Compare both results" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 8: COMPARE -> SPEEDSELECT progression
	-- clear is ignored in this state
	-- state changes only once confirm = '1'
        clear <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        clear <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "1101" AND cmp = '1' ;
        ASSERT passed REPORT "Soft reset must not change comparison" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0000" AND p1clear = '1' AND p2clear = '1' ;
        ASSERT passed REPORT "New round returns to speed selection" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

-- test 9: priority: hardreset > softreset
        confirm <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        confirm <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0001" ;
        ASSERT passed REPORT "New game started" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;
    -- when reset = '1', FSM goes to SPEEDSELECT even with clear = '1'
        reset <= '1' ;
        clear <= '1' ;
        WAIT UNTIL clk = '1' ;
        WAIT FOR 1 ns ;
        passed := code = "0000" AND p1clear = '1' AND p2clear = '1' AND
                  latch_en = '0' AND p1stop = '0' AND p2stop = '0' ;
        ASSERT passed REPORT "Hard reset returns to speed selection and clears both results" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

        reset <= '0' ;
        clear <= '0' ;
        WAIT FOR 1 ns ;
        passed := code = "0000" AND run_en = '0' ;
        ASSERT passed REPORT "FSM remains at speed selection after reset" SEVERITY ERROR ;
        IF NOT passed THEN
            errors := errors + 1 ;
        END IF ;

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
