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
use ieee.numeric_std.all;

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
        procedure check(ok : boolean; msg : string) is
        begin
            assert ok report msg severity error;
            if not ok then errors := errors + 1; end if;
        end procedure;
        procedure cycles(n : natural := 1) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
                wait for 1 ns;
            end loop;
        end procedure;
        procedure reset_fsm is
        begin
            reset <= '1'; clear <= '0'; stop <= '0'; confirm <= '0'; holdend <= '0'; valid <= '1'; cycles;
            check(code = states(0) and p1clear = '1' and p2clear = '1' and latch_en = '0' and p1stop = '0' and p2stop = '0', "Reset state and strobes");
            reset <= '0'; cycles;
        end procedure;
        procedure verify_state(s : natural) is
        begin
            check(code = states(s), "Unexpected state " & integer'image(s));
            if s = 1 or s = 2 or s = 5 or s = 8 then check(holdenable = '1', "Timed state enable");
            else check(holdenable = '0', "Hold enabled outside timed state"); end if;
            if s = 4 or s = 7 then check(run_en = '1', "RUN enable");
            else check(run_en = '0', "Unexpected RUN enable"); end if;
            if s = 3 or s = 6 then check(load = '1', "Ready must load start digit"); end if;
            if s >= 6 and s <= 8 then check(player = '1', "P2 player indication"); end if;
            if s = 9 then check(cmp = '1', "Compare enable"); end if;
        end procedure;
        procedure walk(last : natural) is
        begin
            for s in 0 to last loop
                verify_state(s);
                if s /= 4 and s /= 7 then
                    stop <= '1'; wait for 1 ns; check(p1stop = '0' and p2stop = '0', "Stop outside RUN");
                    cycles; stop <= '0'; verify_state(s);
                end if;
                if s < last then
                    case s is
                        when 0 | 3 | 6 => confirm <= '1';
                        when 1 | 2 | 5 | 8 => holdend <= '1';
                        when 4 | 7 => stop <= '1';
                        when others => null;
                    end case;
                    wait for 1 ns;
                    if s = 0 then check(latch_en = '1', "Round latch pulse"); end if;
                    if s = 4 then check(p1stop = '1' and p2stop = '0', "P1 capture pulse"); end if;
                    if s = 7 then check(p1stop = '0' and p2stop = '1', "P2 capture pulse"); end if;
                    check(holdclear = '1', "Transition must clear hold counter");
                    cycles; confirm <= '0'; holdend <= '0'; stop <= '0'; wait for 1 ns;
                    check(latch_en = '0' and p1stop = '0' and p2stop = '0' and holdclear = '0', "Strobes must end after event");
                end if;
            end loop;
        end procedure;

    begin
        reset_fsm; valid <= '0'; wait for 1 ns;
        confirm <= '1'; wait for 1 ns; check(reject = '1' and latch_en = '0', "Invalid confirm rejected");
        cycles; confirm <= '0'; wait for 1 ns; check(code = states(0) and reject = '0', "Invalid confirm state/pulse");
        valid <= '1'; walk(9);
        clear <= '1'; cycles; clear <= '0'; check(code = states(9), "Soft reset ignored in compare");
        confirm <= '1'; cycles; confirm <= '0'; check(code = states(0) and p1clear = '1' and p2clear = '1', "New round clears results");
        -- Reset from every legal state.
        for s in 0 to 9 loop
            reset_fsm; walk(s); reset_fsm;
        end loop;
        -- Soft reset from all states. P1-only clear is a requirement; current RTL also clears P2.
        for s in 0 to 9 loop
            reset_fsm; walk(s); clear <= '1'; cycles; clear <= '0'; wait for 1 ns;
            if s >= 3 and s <= 5 then
                check(code = states(3) and p1clear = '1' and p2clear = '0', "P1 soft reset must clear P1 only");
            elsif s >= 6 and s <= 8 then
                check(code = states(6) and p1clear = '0' and p2clear = '1', "P2 soft reset must preserve P1");
            else check(code = states(s), "Soft reset changed setup/final state"); end if;
        end loop;
        for s in 4 to 7 loop
            if s = 4 or s = 7 then
                reset_fsm; walk(s); stop <= '1'; clear <= '1'; wait for 1 ns;
                check(p1stop = '0' and p2stop = '0', "Soft reset must suppress capture");
                cycles; stop <= '0'; clear <= '0';
                check(code = states(s-1), "Soft reset beats stop");
            end if;
        end loop;
        reset_fsm; walk(5); clear <= '1'; holdend <= '1'; cycles; clear <= '0'; holdend <= '0';
        check(code = states(3), "Soft reset beats holdend");
        reset_fsm; walk(8); clear <= '1'; reset <= '1'; cycles; check(code = states(0), "Hard reset beats soft");
        report "Illegal enumerated state needs simulator-specific fault injection; see README" severity warning;
        if errors = 0 then
            report "tb_MainFSM: PASS" severity note;
        else
            report "tb_MainFSM: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
