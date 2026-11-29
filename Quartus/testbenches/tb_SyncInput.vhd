-- File: tb_SyncInput.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of SyncInput.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_SyncInput is end tb_SyncInput;
architecture test of tb_SyncInput is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal pressed : std_logic := '0';
    signal rawlow, pulse_low, pulse_high : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    rawlow <= not pressed;
    low_dut : entity work.SyncInput generic map (true, 4)
        port map (clk, reset, rawlow, pulse_low);
    high_dut : entity work.SyncInput generic map (false, 4)
        port map (clk, reset, pressed, pulse_high);
    stimulus : process
        variable errors : natural := 0;
        variable pulse_count, expected_count, sample_clocks : natural;
        variable previous : std_logic := '0';
        variable raw_press_time : time;
        variable passed : boolean;
    begin
        wait for 41 ns;
        reset <= '0';

        -- Each case sets up the next button action and expected pulse count.
        -- The same checks run for both active-low and active-high instances.
        for scenario in 1 to 19 loop
            expected_count := 0;
            case scenario is
                when 1 => -- Initial release, arm the input
                    sample_clocks := 8;
                when 2 => -- Clean press, first two synchronizer clocks
                    pressed <= '1';
                    raw_press_time := now;
                    sample_clocks := 2;
                when 3 => -- Pulse on third sampled clock
                    sample_clocks := 1;
                    expected_count := 1;
                when 4 => -- Long hold, no repeated pulses
                    sample_clocks := 12;
                when 5 => -- Release too briefly
                    pressed <= '0';
                    sample_clocks := 1;
                when 6 => -- Press again before rearming
                    pressed <= '1';
                    sample_clocks := 8;
                when 7 => -- Stable release
                    pressed <= '0';
                    sample_clocks := 8;
                when 8 => -- New press accepted
                    pressed <= '1';
                    sample_clocks := 8;
                    expected_count := 1;
                when 9 => -- Release for bounce test
                    pressed <= '0';
                    sample_clocks := 8;
                when 10 => -- First bouncing edge
                    pressed <= '1';
                    sample_clocks := 1;
                when 11 => -- Bounce low for one clock
                    pressed <= '0';
                    sample_clocks := 1;
                when 12 => -- Final press, one pulse total
                    pressed <= '1';
                    sample_clocks := 10;
                    expected_count := 1;
                when 13 => -- Stable release for edge-alignment test
                    pressed <= '0';
                    sample_clocks := 8;
                when 14 => -- Raw edge exactly on a clock edge
                    wait until clk = '1';
                    pressed <= '1';
                    sample_clocks := 8;
                    expected_count := 1;
                when 15 => -- Reset while still held
                    reset <= '1';
                    sample_clocks := 2;
                when 16 => -- Release reset, not button
                    reset <= '0';
                    sample_clocks := 12;
                when 17 => -- Release button and rearm
                    pressed <= '0';
                    sample_clocks := 8;
                when 18 => -- Press after reset
                    pressed <= '1';
                    sample_clocks := 8;
                    expected_count := 1;
                when others => -- Final release
                    pressed <= '0';
                    sample_clocks := 8;
            end case;

            pulse_count := 0;
            for sample in 1 to sample_clocks loop
                wait until clk = '1'; wait for 1 ns;
                passed := pulse_low = pulse_high and
                          (pulse_low = '0' or pulse_low = '1');
                assert passed report "Polarity mismatch or unknown pulse" severity error;
                if not passed then errors := errors + 1; end if;

                passed := not (previous = '1' and pulse_low = '1');
                assert passed report "Pulse wider than one clock" severity error;
                if not passed then errors := errors + 1; end if;
                if pulse_low = '1' then
                    pulse_count := pulse_count + 1;
                end if;
                previous := pulse_low;
            end loop;
            passed := pulse_count = expected_count;
            assert passed report "Unexpected pulse count, scenario " & integer'image(scenario) severity error;
            if not passed then errors := errors + 1; end if;
            if scenario = 3 then
                report "Raw press to sampled pulse: " & time'image(now - raw_press_time) severity note;
            end if;
        end loop;
        if errors = 0 then
            report "tb_SyncInput: PASS" severity note;
        else
            report "tb_SyncInput: FAIL" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
