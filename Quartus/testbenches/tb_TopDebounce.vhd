-- File: tb_TopDebounce.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of TopDebounce.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_TopDebounce is end tb_TopDebounce;
architecture test of tb_TopDebounce is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    type glyph_table is array(0 to 31) of std_logic_vector(6 downto 0);
    constant glyph : glyph_table := (
        "1000000", "1111001", "0100100", "0110000",
        "0011001", "0010010", "0000010", "1111000",
        "0000000", "0011000", "0001000", "0000110",
        "0010000", "1111001", "1000111", "1001000",
        "0011100", "0001100", "0101111", "0010010",
        "1001110", "1000001", "0011001", "0111111",
        "0110111", "0100001", "0001001", "1111111",
        "1111111", "1111111", "1111111", "1111111");
    constant EASY_BIT : positive := 24;
    constant MED_BIT : positive := 23;
    constant HARD_BIT : positive := 22;
    constant DB : positive := 500_000;
    constant HC : positive := 75_000_000;
    constant LIMIT : time := 12 sec;
    signal key : std_logic_vector(3 downto 0) := "1111";
    signal sw : std_logic_vector(9 downto 0) := "0000000001";
    signal leds : std_logic_vector(9 downto 0);
    signal h0,h1,h2,h3,h4,h5 : std_logic_vector(6 downto 0);
    signal hexbus : std_logic_vector(41 downto 0);
    signal hex_digit, current_led : integer := -1;
    signal debounce_reset : std_logic := '1';
    signal debounce_raw : std_logic := '1';
    signal debounce_pulse : std_logic;

    type led_table is array (0 to 9) of std_logic_vector(9 downto 0);
    constant led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000");

    -- Expected active-low HEX screens (HEX5 through HEX0).
    constant SCREEN_BLANK : std_logic_vector(41 downto 0) := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27);
    constant SCREEN_EASY : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19);
    constant SCREEN_MEDIUM : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25);
    constant SCREEN_HARD : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18);
    constant SCREEN_P1_READY : std_logic_vector(41 downto 0) := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22);

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.ReactionTimer
        generic map (EASYSPEED => EASY_BIT, MEDIUMSPEED => MED_BIT, HARDSPEED => HARD_BIT,
                     DEBOUNCE => DB, HOLDCYCLES => HC, LFSRSEED => x"ACE1")
        port map (CLOCK_50 => clk, KEY => key, SW => sw, LEDR => leds,
                  HEX0 => h0, HEX1 => h1, HEX2 => h2, HEX3 => h3, HEX4 => h4, HEX5 => h5);
    hexbus <= h5 & h4 & h3 & h2 & h1 & h0;
    -- Decode visible HEX0 and LEDR without functions.
    with h0 select
        hex_digit <= 0 when "1000000",
                     1 when "1111001",
                     2 when "0100100",
                     3 when "0110000",
                     4 when "0011001",
                     5 when "0010010",
                     6 when "0000010",
                     7 when "1111000",
                     8 when "0000000",
                     9 when "0011000",
                     -1 when others;
    with leds select
        current_led <= 0 when "0000000001",
                       1 when "0000000010",
                       2 when "0000000100",
                       3 when "0000001000",
                       4 when "0000010000",
                       5 when "0000100000",
                       6 when "0001000000",
                       7 when "0010000000",
                       8 when "0100000000",
                       9 when "1000000000",
                       -1 when others;
    debounce_probe : entity work.SyncInput generic map (true, DB)
        port map (clk, debounce_reset, debounce_raw, debounce_pulse);
    stimulus : process
        variable errors : natural := 0;
        variable target : integer := 0;
        variable test_code : std_logic_vector(2 downto 0);
        variable expected_spacing : time;
        variable previous_leds : std_logic_vector(9 downto 0);
        variable step_start : time;
        variable previous_digit : integer;
        variable target_digit : integer;
        variable observed_digit : integer;
        variable first_digit : integer;
        variable hold_start : time;
        variable hold_end : time;
        variable first_step : time;
        variable step_interval : time;
        variable raw_stop_time : time;
        variable selected_code : std_logic_vector(2 downto 0);
        variable expected_screen : std_logic_vector(41 downto 0);
        variable passed : boolean;
    begin
        -- Separate real-window probe: press immediately after 2-FF synchronization,
        -- require a full stable RELEASE window before rearm.
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        debounce_reset <= '0';
        for clock_cycle in 1 to DB+4 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        debounce_raw <= '0';
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := debounce_pulse = '1';
        assert passed report "Real press latency" severity error;
        if not passed then errors := errors + 1; end if;
        wait until clk = '1'; wait for 1 ns;
        passed := debounce_pulse = '0';
        assert passed report "One clock pulse" severity error;
        if not passed then errors := errors + 1; end if;
        debounce_raw <= '1';
        for clock_cycle in 1 to DB-5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        debounce_raw <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := debounce_pulse = '0';
        assert passed report "Short release should not rearm" severity error;
        if not passed then errors := errors + 1; end if;
        debounce_raw <= '1';
        for clock_cycle in 1 to DB+3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        debounce_raw <= '0';
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := debounce_pulse = '1';
        assert passed report "Full 10ms stable release rearms" severity error;
        if not passed then errors := errors + 1; end if;
        debounce_raw <= '1';
        for speed_number in 1 to 3 loop
            case speed_number is
                when 1 =>
                    test_code := "001";
                    expected_spacing := 671088640 ns;
                when 2 =>
                    test_code := "010";
                    expected_spacing := 335544320 ns;
                when others =>
                    test_code := "100";
                    expected_spacing := 167772160 ns;
            end case;
            -- Real speed
            -- Hard reset
            key <= "0111";
            for clock_cycle in 1 to 5 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            passed := hexbus = SCREEN_BLANK;
            assert passed report "Hard reset blanks displays while held" severity error;
            if not passed then errors := errors + 1; end if;
            passed := leds = "0000000000";
            assert passed report "Hard reset LEDs" severity error;
            if not passed then errors := errors + 1; end if;
            key <= "1111";
            for clock_cycle in 1 to DB+8 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            sw(2 downto 0) <= test_code;
            for clock_cycle in 1 to DB+6 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            -- Pulse button
            key(0) <= '0';
            for clock_cycle in 1 to 5 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            key(0) <= '1';
            -- Speed screen
            selected_code := test_code;
            case selected_code is
                when "001" => expected_screen := SCREEN_EASY;
                when "010" => expected_screen := SCREEN_MEDIUM;
                when "100" => expected_screen := SCREEN_HARD;
                when others => expected_screen := SCREEN_ERROR;
            end case;
            if hexbus /= expected_screen then
                wait until hexbus = expected_screen for LIMIT;
            end if;
            wait for 1 ns;
            passed := hexbus = expected_screen;
            assert passed report "Incorrect confirmed speed screen" severity error;
            if not passed then errors := errors + 1; end if;
            hold_start := now;
            wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
            wait for 1 ns;
            hold_end := now;
            report "Visible announcement interval: " & time'image(hold_end-hold_start) severity note;
            -- Registered timer/FSM/display can introduce one extra edge.
            passed := abs((hold_end-hold_start)-HC*PERIOD) <= PERIOD;
            assert passed report "Announcement duration differs by more than pipeline clock" severity error;
            if not passed then errors := errors + 1; end if;
            target_digit := hex_digit;
            passed := target_digit >= 0;
            assert passed report "Real target screen" severity error;
            if not passed then errors := errors + 1; end if;
            -- Ready
            -- Await screen
            if hexbus /= SCREEN_P1_READY then
                wait until hexbus = SCREEN_P1_READY for LIMIT;
            end if;
            wait for 1 ns;
            passed := hexbus = SCREEN_P1_READY;
            assert passed report "Screen: " & ("Player ready") severity error;
            if not passed then errors := errors + 1; end if;
            -- Start run
            key(0) <= '0';
            if current_led < 0 then
                wait until current_led >= 0 for LIMIT;
            end if;
            wait for 1 ns;
            first_digit := current_led;
            passed := first_digit >= 0;
            assert passed report "First run LED must be one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if first_digit < 0 then
                first_digit := 0;
            end if;
            key(0) <= '1';
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            observed_digit := current_led;
            first_step := now-step_start;
            passed := observed_digit >= 0 and previous_digit >= 0;
            assert passed report "LED change must remain one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if observed_digit >= 0 and previous_digit >= 0 then
                passed := observed_digit = (previous_digit+1) mod 10;
                assert passed report "LED order/wrap" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            if observed_digit < 0 then
                observed_digit := 0;
            end if;
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            observed_digit := current_led;
            step_interval := now-step_start;
            passed := observed_digit >= 0 and previous_digit >= 0;
            assert passed report "LED change must remain one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if observed_digit >= 0 and previous_digit >= 0 then
                passed := observed_digit = (previous_digit+1) mod 10;
                assert passed report "LED order/wrap" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            if observed_digit < 0 then
                observed_digit := 0;
            end if;
            report "First step: " & time'image(first_step) & "; recurring: " & time'image(step_interval) severity note;
            passed := abs(step_interval-expected_spacing) <= 2 ns;
            assert passed report "Chosen real step spacing" severity error;
            if not passed then errors := errors + 1; end if;
            passed := abs(first_step-expected_spacing) <= 2 ns;
            assert passed report "First interval should be full length" severity error;
            if not passed then errors := errors + 1; end if;
            -- Stop immediately after a fresh LED update, not near a tick.
            raw_stop_time := now;
            key(1) <= '0';
            -- Got screen
            if hexbus(41 downto 7) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) then
                wait until hexbus(41 downto 7) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
            end if;
            wait for 1 ns;
            target_digit := hex_digit;
            passed := target_digit >= 0;
            assert passed report "GOT must show a digit" severity error;
            if not passed then errors := errors + 1; end if;
            if target_digit < 0 then
                target_digit := 0;
            end if;
            passed := leds = led_pattern(target_digit);
            assert passed report "Captured LED must hold in GOT" severity error;
            if not passed then errors := errors + 1; end if;
            key(1) <= '1';
            passed := target_digit = observed_digit;
            assert passed report "Real stop digit" severity error;
            if not passed then errors := errors + 1; end if;
            report "Raw Stop to visible GOT: " & time'image(now-raw_stop_time) & "; inspect P1valid one edge earlier" severity note;
            passed := abs((now-raw_stop_time)-5*PERIOD) <= 2 ns;
            assert passed report "Raw Stop to GOT latency (expected 5 sampled edges)" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        report "Speed-up: hold 75000000/24 = 3125000; release 500000/4 = 125000; step 2**19 = 524288 for each difficulty" severity note;
        if errors = 0 then
            report "tb_TopDebounce: PASS" severity note;
        else
            report "tb_TopDebounce: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
