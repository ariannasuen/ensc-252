-- File: tb_MainFSM.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of MainFSM.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_MainFSM is end tb_MainFSM;
architecture test of tb_MainFSM is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal clear, stop, confirm, valid, holdend : std_logic := '0';
    signal reject, holdenable, holdclear, latch_en, load, run_en : std_logic;
    signal p1stop, p2stop, p1clear, p2clear, cmp, player : std_logic;
    signal code : std_logic_vector(3 downto 0);
    type states_t is array(0 to 9) of std_logic_vector(3 downto 0);
    constant states : states_t := ("0000","0001","0011","0010","0110","0111","0101","0100","1100","1101");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.MainFSM port map(clk,reset,clear,stop,confirm,valid,reject,
        holdend,holdenable,holdclear,latch_en,load,run_en,p1stop,p2stop,p1clear,p2clear,cmp,code,player);
    stimulus : process
        variable errors : natural := 0;
        variable last_state, expected_state : natural;
        variable passed : boolean;
    begin
        -- Start with invalid speed confirmation.
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        reset <= '0'; valid <= '0'; confirm <= '1';
        wait for 1 ns;
        passed := reject = '1' and latch_en = '0';
        assert passed report "Invalid speed must be rejected" severity error;
        if not passed then errors := errors + 1; end if;
        wait until clk = '1'; wait for 1 ns;
        confirm <= '0'; wait for 1 ns;
        passed := code = "0000" and reject = '0';
        assert passed report "Invalid confirm changed state or repeated" severity error;
        if not passed then errors := errors + 1; end if;

        -- 0: complete game. 1..10: hard reset from every state.
        -- 11..20: soft reset from every state. 21..24: simultaneous events.
        for scenario in 0 to 24 loop
            reset <= '1'; clear <= '0'; stop <= '0';
            confirm <= '0'; holdend <= '0'; valid <= '1';
            wait until clk = '1'; wait for 1 ns;
            passed := code = "0000" and p1clear = '1' and p2clear = '1' and
                      latch_en = '0' and p1stop = '0' and p2stop = '0';
            assert passed report "Reset state or strobes" severity error;
            if not passed then errors := errors + 1; end if;
            reset <= '0'; wait for 1 ns;

            case scenario is
                when 0 => last_state := 9;
                when 1 to 10 => last_state := scenario - 1;
                when 11 to 20 => last_state := scenario - 11;
                when 21 => last_state := 4;
                when 22 => last_state := 7;
                when 23 => last_state := 5;
                when others => last_state := 8;
            end case;

            -- Walk through the FSM up to the selected state.
            for s in 0 to last_state loop
                passed := code = states(s);
                assert passed report "Unexpected FSM state " & integer'image(s) severity error;
                if not passed then errors := errors + 1; end if;
                if s = 1 or s = 2 or s = 5 or s = 8 then
                    passed := holdenable = '1';
                else
                    passed := holdenable = '0';
                end if;
                assert passed report "Incorrect hold enable" severity error;
                if not passed then errors := errors + 1; end if;
                if s = 4 or s = 7 then
                    passed := run_en = '1';
                else
                    passed := run_en = '0';
                end if;
                assert passed report "Incorrect sequence enable" severity error;
                if not passed then errors := errors + 1; end if;
                if s = 3 or s = 6 then
                    passed := load = '1';
                    assert passed report "Ready must load start digit" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;
                if s >= 6 and s <= 8 then
                    passed := player = '1';
                    assert passed report "Incorrect P2 indication" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;
                if s = 9 then
                    passed := cmp = '1';
                    assert passed report "Compare not enabled" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;

                if s /= 4 and s /= 7 then
                    stop <= '1'; wait for 1 ns;
                    passed := p1stop = '0' and p2stop = '0';
                    assert passed report "Stop accepted outside RUN" severity error;
                    if not passed then errors := errors + 1; end if;
                    wait until clk = '1'; wait for 1 ns;
                    stop <= '0'; wait for 1 ns;
                    passed := code = states(s);
                    assert passed report "Stop changed a non-RUN state" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;

                if s < last_state then
                    case s is
                        when 0 | 3 | 6 => confirm <= '1';
                        when 1 | 2 | 5 | 8 => holdend <= '1';
                        when 4 | 7 => stop <= '1';
                        when others => null;
                    end case;
                    wait for 1 ns;
                    case s is
                        when 0 => passed := latch_en = '1';
                        when 4 => passed := p1stop = '1' and p2stop = '0';
                        when 7 => passed := p1stop = '0' and p2stop = '1';
                        when others => passed := true;
                    end case;
                    assert passed report "Missing round latch or capture strobe" severity error;
                    if not passed then errors := errors + 1; end if;
                    passed := holdclear = '1';
                    assert passed report "Transition must clear hold timer" severity error;
                    if not passed then errors := errors + 1; end if;
                    wait until clk = '1'; wait for 1 ns;
                    confirm <= '0'; holdend <= '0'; stop <= '0';
                    wait for 1 ns;
                    passed := latch_en = '0' and p1stop = '0' and p2stop = '0' and holdclear = '0';
                    assert passed report "Strobes must end after event" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;
            end loop;

            -- Apply reset/new-round/simultaneous inputs in selected state.
            case scenario is
                when 0 =>
                    clear <= '1'; wait until clk = '1'; wait for 1 ns;
                    clear <= '0';
                    passed := code = "1101";
                    assert passed report "Soft reset changed comparison" severity error;
                    if not passed then errors := errors + 1; end if;
                    confirm <= '1'; expected_state := 0;
                when 1 to 10 =>
                    reset <= '1'; expected_state := 0;
                when 11 to 20 =>
                    clear <= '1';
                    if last_state >= 3 and last_state <= 5 then
                        expected_state := 3;
                    elsif last_state >= 6 and last_state <= 8 then
                        expected_state := 6;
                    else
                        expected_state := last_state;
                    end if;
                when 21 | 22 =>
                    clear <= '1'; stop <= '1'; expected_state := last_state - 1;
                    wait for 1 ns;
                    passed := p1stop = '0' and p2stop = '0';
                    assert passed report "Soft reset must suppress capture" severity error;
                    if not passed then errors := errors + 1; end if;
                when 23 =>
                    clear <= '1'; holdend <= '1'; expected_state := 3;
                when others =>
                    clear <= '1'; reset <= '1'; expected_state := 0;
            end case;
            wait until clk = '1'; wait for 1 ns;
            clear <= '0'; stop <= '0'; confirm <= '0'; holdend <= '0';
            wait for 1 ns;
            passed := code = states(expected_state);
            assert passed report "Reset or new-round state, scenario " & integer'image(scenario) severity error;
            if not passed then errors := errors + 1; end if;
            if expected_state = 0 then
                passed := p1clear = '1' and p2clear = '1';
            elsif expected_state = 3 and scenario >= 11 then
                passed := p1clear = '1' and p2clear = '0';
            elsif expected_state = 6 and scenario >= 11 then
                passed := p1clear = '0' and p2clear = '1';
            else
                passed := true;
            end if;
            assert passed report "Result clear signals incorrect" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        report "Illegal state injection requires simulator force; see README" severity warning;
        if errors = 0 then
            report "tb_MainFSM: PASS" severity note;
        else
            report "tb_MainFSM: FAIL" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
