-- File: tb_ClockSpeed.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of ClockSpeed.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ClockSpeed is end tb_ClockSpeed;
architecture test of tb_ClockSpeed is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal run_en : std_logic := '0';
    signal sel : std_logic_vector(2 downto 0) := "001";
    signal raw_speed, previous, tick : std_logic := '0';

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.ClockSpeed generic map (N => 6, easy => 3, medium => 2, hard => 1)
        port map (clk, reset, run_en, sel, raw_speed);
    -- Same edge detector as ReactionTimer; raw_speed is NOT a tick.
    process(clk) begin
        if rising_edge(clk) then
            if reset = '1' or run_en = '0' then previous <= '0';
            else previous <= raw_speed; end if;
        end if;
    end process;
    tick <= raw_speed and not previous and run_en;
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
        procedure test_speed(code : std_logic_vector(2 downto 0); interval : positive) is
            variable last, count : natural := 0;
            variable prev_tick : std_logic := '0';
        begin
            run_en <= '0'; sel <= code; cycles(3);
            check(raw_speed = '0' and tick = '0', "Disable did not clear");
            run_en <= '1';
            for i in 1 to 3*interval loop
                cycles;
                check(not (tick = '1' and prev_tick = '1'), "Tick wider than one clock");
                if tick = '1' then
                    if count = 0 then
                        check(i = interval, "First tick must follow full interval (known bit-counter mismatch)");
                    else check(i-last = interval, "Incorrect recurring interval"); end if;
                    count := count + 1; last := i;
                end if;
                prev_tick := tick;
            end loop;
            check(count >= 2, "Missing ticks");
            run_en <= '0'; cycles(3); check(raw_speed = '0' and tick = '0', "Disable/reset counter");
        end procedure;

    begin
        cycles(2); reset <= '0';
        test_speed("001", 16); test_speed("010", 8); test_speed("100", 4);
        test_speed("111", 8); -- documented medium fallback
        sel <= "001"; run_en <= '1'; cycles(3); reset <= '1'; cycles;
        check(raw_speed = '0' and tick = '0', "Mid-count reset");
        reset <= '0'; run_en <= '0'; cycles(3); test_speed("001",16);
        if errors = 0 then
            report "tb_ClockSpeed: PASS" severity note;
        else
            report "tb_ClockSpeed: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
