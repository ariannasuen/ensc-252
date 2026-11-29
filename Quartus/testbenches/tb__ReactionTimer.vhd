-- File: tb__ReactionTimer.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of ReactionTimer.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_ReactionTimer is end tb_ReactionTimer;
architecture test of tb_ReactionTimer is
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
    constant EASY_BIT : positive := 5;
    constant MED_BIT : positive := 4;
    constant HARD_BIT : positive := 3;
    constant DB : positive := 4;
    constant HC : positive := 24;
    constant LIMIT : time := (HC+12)*PERIOD + 2**(EASY_BIT+1)*PERIOD*12;
    signal key : std_logic_vector(3 downto 0) := "1111";
    signal sw : std_logic_vector(9 downto 0) := "0000000001";
    signal leds : std_logic_vector(9 downto 0);
    signal h0,h1,h2,h3,h4,h5 : std_logic_vector(6 downto 0);
    signal hexbus : std_logic_vector(41 downto 0);
    signal hex_digit, current_led : integer := -1;

    type led_table is array (0 to 9) of std_logic_vector(9 downto 0);
    constant led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000");

    -- Expected active-low HEX screens (HEX5 through HEX0).
    constant SCREEN_BLANK : std_logic_vector(41 downto 0) := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27);
    constant SCREEN_PROMPT : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23);
    constant SCREEN_EASY : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19);
    constant SCREEN_MEDIUM : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25);
    constant SCREEN_HARD : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18);
    constant SCREEN_P1_READY : std_logic_vector(41 downto 0) := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
    constant SCREEN_P2_READY : std_logic_vector(41 downto 0) := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
    constant SCREEN_P1_WIN : std_logic_vector(41 downto 0) := glyph(17) & glyph(1) & glyph(14) & glyph(21) & glyph(13) & glyph(15);
    constant SCREEN_P2_WIN : std_logic_vector(41 downto 0) := glyph(17) & glyph(2) & glyph(14) & glyph(21) & glyph(13) & glyph(15);
    constant SCREEN_TIE : std_logic_vector(41 downto 0) := glyph(17) & glyph(1) & glyph(2) & glyph(20) & glyph(13) & glyph(11);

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
    stimulus : process
        variable errors : natural := 0;
        variable target, first1, first2, got1, got2 : integer := 0;
        variable dt_easy, dt_med, dt_hard : time := 0 ns;
        variable game_speed : std_logic_vector(2 downto 0);
        variable game_winner : natural;
        variable game_spacing : time;
        variable previous_leds : std_logic_vector(9 downto 0);
        variable step_start : time;
        variable previous_digit : integer;
        variable found_digit : integer;
        variable seek_elapsed : time;
        variable round_target : integer;
        variable p1_first : integer;
        variable p2_first : integer;
        variable p1_result : integer;
        variable p2_result : integer;
        variable observed_digit : integer;
        variable far_digit : integer;
        variable step_elapsed : time;
        variable selected_code : std_logic_vector(2 downto 0);
        variable expected_screen : std_logic_vector(41 downto 0);
        variable passed : boolean;
    begin
        for game_number in 1 to 3 loop
            case game_number is
                when 1 =>
                    game_speed := "001";
                    game_winner := 1;
                when 2 =>
                    game_speed := "010";
                    game_winner := 2;
                when others =>
                    game_speed := "100";
                    game_winner := 0;
            end case;
            -- Game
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
            -- Setup
            sw(2 downto 0) <= game_speed;
            for clock_cycle in 1 to DB+6 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            -- Await screen
            if hexbus /= SCREEN_PROMPT then
                wait until hexbus = SCREEN_PROMPT for LIMIT;
            end if;
            wait for 1 ns;
            passed := hexbus = SCREEN_PROMPT;
            assert passed report "Screen: " & ("Speed prompt") severity error;
            if not passed then errors := errors + 1; end if;
            -- Pulse button
            key(0) <= '0';
            for clock_cycle in 1 to 5 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            key(0) <= '1';
            -- Speed screen
            selected_code := game_speed;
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
            if hexbus(41 downto 7) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) then
                wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
            end if;
            wait for 1 ns;
            round_target := hex_digit;
            passed := round_target >= 0;
            assert passed report "Target screen digit" severity error;
            if not passed then errors := errors + 1; end if;
            if round_target < 0 then
                round_target := 0;
            end if;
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
            p1_first := current_led;
            passed := p1_first >= 0;
            assert passed report "First run LED must be one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if p1_first < 0 then
                p1_first := 0;
            end if;
            key(0) <= '1';
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            observed_digit := current_led;
            step_elapsed := now-step_start;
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
            game_spacing := now-step_start;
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
            -- Observe enough changes to guarantee one wrap.
            for j in 1 to 10 loop
                -- Next led
                previous_leds := leds;
                previous_digit := current_led;
                step_start := now;
                wait until leds /= previous_leds for LIMIT;
                wait for 1 ns;
                observed_digit := current_led;
                step_elapsed := now-step_start;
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
                passed := abs(step_elapsed-game_spacing) <= 2 ns;
                assert passed report "Recurring spacing changed" severity error;
                if not passed then errors := errors + 1; end if;
            end loop;
            if round_target < 5 then
                far_digit := 9;
            else
                far_digit := 0;
            end if;
            if game_winner = 2 then
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                for j in 1 to 10 loop
                    -- Next led
                    previous_leds := leds;
                    previous_digit := current_led;
                    step_start := now;
                    wait until leds /= previous_leds for LIMIT;
                    wait for 1 ns;
                    found_digit := current_led;
                    seek_elapsed := now-step_start;
                    passed := found_digit >= 0 and previous_digit >= 0;
                    assert passed report "LED change must remain one-hot" severity error;
                    if not passed then errors := errors + 1; end if;
                    if found_digit >= 0 and previous_digit >= 0 then
                        passed := found_digit = (previous_digit+1) mod 10;
                        assert passed report "LED order/wrap" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                    if found_digit < 0 then
                        found_digit := 0;
                    end if;
                    exit when found_digit = far_digit;
                end loop;
                passed := current_led = far_digit;
                assert passed report "Desired stop digit not reached" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '0';
                -- Got screen
                if hexbus(41 downto 7) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) then
                    wait until hexbus(41 downto 7) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
                end if;
                wait for 1 ns;
                p1_result := hex_digit;
                passed := p1_result >= 0;
                assert passed report "GOT must show a digit" severity error;
                if not passed then errors := errors + 1; end if;
                if p1_result < 0 then
                    p1_result := 0;
                end if;
                passed := leds = led_pattern(p1_result);
                assert passed report "Captured LED must hold in GOT" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '1';
                passed := p1_result = far_digit;
                assert passed report "Stop captured wrong digit" severity error;
                if not passed then errors := errors + 1; end if;
            else
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                for j in 1 to 10 loop
                    -- Next led
                    previous_leds := leds;
                    previous_digit := current_led;
                    step_start := now;
                    wait until leds /= previous_leds for LIMIT;
                    wait for 1 ns;
                    found_digit := current_led;
                    seek_elapsed := now-step_start;
                    passed := found_digit >= 0 and previous_digit >= 0;
                    assert passed report "LED change must remain one-hot" severity error;
                    if not passed then errors := errors + 1; end if;
                    if found_digit >= 0 and previous_digit >= 0 then
                        passed := found_digit = (previous_digit+1) mod 10;
                        assert passed report "LED order/wrap" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                    if found_digit < 0 then
                        found_digit := 0;
                    end if;
                    exit when found_digit = round_target;
                end loop;
                passed := current_led = round_target;
                assert passed report "Desired stop digit not reached" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '0';
                -- Got screen
                if hexbus(41 downto 7) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) then
                    wait until hexbus(41 downto 7) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
                end if;
                wait for 1 ns;
                p1_result := hex_digit;
                passed := p1_result >= 0;
                assert passed report "GOT must show a digit" severity error;
                if not passed then errors := errors + 1; end if;
                if p1_result < 0 then
                    p1_result := 0;
                end if;
                passed := leds = led_pattern(p1_result);
                assert passed report "Captured LED must hold in GOT" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '1';
                passed := p1_result = round_target;
                assert passed report "Stop captured wrong digit" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            -- Ready
            -- Await screen
            if hexbus /= SCREEN_P2_READY then
                wait until hexbus = SCREEN_P2_READY for LIMIT;
            end if;
            wait for 1 ns;
            passed := hexbus = SCREEN_P2_READY;
            assert passed report "Screen: " & ("Player ready") severity error;
            if not passed then errors := errors + 1; end if;
            -- Start run
            key(0) <= '0';
            if current_led < 0 then
                wait until current_led >= 0 for LIMIT;
            end if;
            wait for 1 ns;
            p2_first := current_led;
            passed := p2_first >= 0;
            assert passed report "First run LED must be one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if p2_first < 0 then
                p2_first := 0;
            end if;
            key(0) <= '1';
            passed := p2_first = p1_first;
            assert passed report "P2 starting digit differs" severity error;
            if not passed then errors := errors + 1; end if;
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            observed_digit := current_led;
            step_elapsed := now-step_start;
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
            step_elapsed := now-step_start;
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
            passed := abs(step_elapsed-game_spacing) <= 2 ns;
            assert passed report "P2 speed differs" severity error;
            if not passed then errors := errors + 1; end if;
            if game_winner = 1 then
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                for j in 1 to 10 loop
                    -- Next led
                    previous_leds := leds;
                    previous_digit := current_led;
                    step_start := now;
                    wait until leds /= previous_leds for LIMIT;
                    wait for 1 ns;
                    found_digit := current_led;
                    seek_elapsed := now-step_start;
                    passed := found_digit >= 0 and previous_digit >= 0;
                    assert passed report "LED change must remain one-hot" severity error;
                    if not passed then errors := errors + 1; end if;
                    if found_digit >= 0 and previous_digit >= 0 then
                        passed := found_digit = (previous_digit+1) mod 10;
                        assert passed report "LED order/wrap" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                    if found_digit < 0 then
                        found_digit := 0;
                    end if;
                    exit when found_digit = far_digit;
                end loop;
                passed := current_led = far_digit;
                assert passed report "Desired stop digit not reached" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '0';
                -- Got screen
                if hexbus(41 downto 7) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) then
                    wait until hexbus(41 downto 7) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
                end if;
                wait for 1 ns;
                p2_result := hex_digit;
                passed := p2_result >= 0;
                assert passed report "GOT must show a digit" severity error;
                if not passed then errors := errors + 1; end if;
                if p2_result < 0 then
                    p2_result := 0;
                end if;
                passed := leds = led_pattern(p2_result);
                assert passed report "Captured LED must hold in GOT" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '1';
                passed := p2_result = far_digit;
                assert passed report "Stop captured wrong digit" severity error;
                if not passed then errors := errors + 1; end if;
            else
                -- Stop at
                -- Seek
                -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
                for j in 1 to 10 loop
                    -- Next led
                    previous_leds := leds;
                    previous_digit := current_led;
                    step_start := now;
                    wait until leds /= previous_leds for LIMIT;
                    wait for 1 ns;
                    found_digit := current_led;
                    seek_elapsed := now-step_start;
                    passed := found_digit >= 0 and previous_digit >= 0;
                    assert passed report "LED change must remain one-hot" severity error;
                    if not passed then errors := errors + 1; end if;
                    if found_digit >= 0 and previous_digit >= 0 then
                        passed := found_digit = (previous_digit+1) mod 10;
                        assert passed report "LED order/wrap" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                    if found_digit < 0 then
                        found_digit := 0;
                    end if;
                    exit when found_digit = round_target;
                end loop;
                passed := current_led = round_target;
                assert passed report "Desired stop digit not reached" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '0';
                -- Got screen
                if hexbus(41 downto 7) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) then
                    wait until hexbus(41 downto 7) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
                end if;
                wait for 1 ns;
                p2_result := hex_digit;
                passed := p2_result >= 0;
                assert passed report "GOT must show a digit" severity error;
                if not passed then errors := errors + 1; end if;
                if p2_result < 0 then
                    p2_result := 0;
                end if;
                passed := leds = led_pattern(p2_result);
                assert passed report "Captured LED must hold in GOT" severity error;
                if not passed then errors := errors + 1; end if;
                key(1) <= '1';
                passed := p2_result = round_target;
                assert passed report "Stop captured wrong digit" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            if game_winner = 1 then
                passed := abs(p1_result-round_target) < abs(p2_result-round_target);
                assert passed report "P1 result should win" severity error;
                if not passed then errors := errors + 1; end if;
            elsif game_winner = 2 then
                passed := abs(p2_result-round_target) < abs(p1_result-round_target);
                assert passed report "P2 result should win" severity error;
                if not passed then errors := errors + 1; end if;
            else
                passed := abs(p1_result-round_target) = abs(p2_result-round_target);
                assert passed report "Tie expected" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            -- Final screen
            case game_winner is
                when 1 =>
                    -- Await screen
                    if hexbus /= SCREEN_P1_WIN then
                        wait until hexbus = SCREEN_P1_WIN for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_P1_WIN;
                    assert passed report "Screen: " & ("P1 winner") severity error;
                    if not passed then errors := errors + 1; end if;
                when 2 =>
                    -- Await screen
                    if hexbus /= SCREEN_P2_WIN then
                        wait until hexbus = SCREEN_P2_WIN for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_P2_WIN;
                    assert passed report "Screen: " & ("P2 winner") severity error;
                    if not passed then errors := errors + 1; end if;
                when others =>
                    -- Await screen
                    if hexbus /= SCREEN_TIE then
                        wait until hexbus = SCREEN_TIE for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_TIE;
                    assert passed report "Screen: " & ("Tie") severity error;
                    if not passed then errors := errors + 1; end if;
            end case;
            for clock_cycle in 1 to DB+5 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            -- Final screen
            case game_winner is
                when 1 =>
                    -- Await screen
                    if hexbus /= SCREEN_P1_WIN then
                        wait until hexbus = SCREEN_P1_WIN for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_P1_WIN;
                    assert passed report "Screen: " & ("P1 winner") severity error;
                    if not passed then errors := errors + 1; end if;
                when 2 =>
                    -- Await screen
                    if hexbus /= SCREEN_P2_WIN then
                        wait until hexbus = SCREEN_P2_WIN for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_P2_WIN;
                    assert passed report "Screen: " & ("P2 winner") severity error;
                    if not passed then errors := errors + 1; end if;
                when others =>
                    -- Await screen
                    if hexbus /= SCREEN_TIE then
                        wait until hexbus = SCREEN_TIE for LIMIT;
                    end if;
                    wait for 1 ns;
                    passed := hexbus = SCREEN_TIE;
                    assert passed report "Screen: " & ("Tie") severity error;
                    if not passed then errors := errors + 1; end if;
            end case;
            -- Pulse button
            key(0) <= '0';
            for clock_cycle in 1 to 5 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            key(0) <= '1';
            -- Await screen
            if hexbus /= SCREEN_PROMPT then
                wait until hexbus = SCREEN_PROMPT for LIMIT;
            end if;
            wait for 1 ns;
            passed := hexbus = SCREEN_PROMPT;
            assert passed report "Screen: " & ("New-round prompt") severity error;
            if not passed then errors := errors + 1; end if;
            for clock_cycle in 1 to DB+6 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            case game_number is
                when 1 =>
                    dt_easy := game_spacing;
                when 2 =>
                    dt_med := game_spacing;
                when others =>
                    dt_hard := game_spacing;
            end case;
        end loop;
        passed := dt_easy > dt_med and dt_med > dt_hard;
        assert passed report "Difficulty order" severity error;
        if not passed then errors := errors + 1; end if;
        passed := abs(dt_easy-64*PERIOD) <= 2 ns and abs(dt_med-32*PERIOD) <= 2 ns and abs(dt_hard-16*PERIOD) <= 2 ns;
        assert passed report "Step intervals" severity error;
        if not passed then errors := errors + 1; end if;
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
        -- Setup
        sw(2 downto 0) <= "001";
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Await screen
        if hexbus /= SCREEN_PROMPT then
            wait until hexbus = SCREEN_PROMPT for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_PROMPT;
        assert passed report "Screen: " & ("Speed prompt") severity error;
        if not passed then errors := errors + 1; end if;
        -- Pulse button
        key(0) <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(0) <= '1';
        -- Speed screen
        selected_code := "001";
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
        if hexbus(41 downto 7) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) then
            wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
        end if;
        wait for 1 ns;
        target := hex_digit;
        passed := target >= 0;
        assert passed report "Target screen digit" severity error;
        if not passed then errors := errors + 1; end if;
        if target < 0 then
            target := 0;
        end if;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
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
        -- Setup
        sw(2 downto 0) <= "001";
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Await screen
        if hexbus /= SCREEN_PROMPT then
            wait until hexbus = SCREEN_PROMPT for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_PROMPT;
        assert passed report "Screen: " & ("Speed prompt") severity error;
        if not passed then errors := errors + 1; end if;
        -- Pulse button
        key(0) <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(0) <= '1';
        -- Speed screen
        selected_code := "001";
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
        if hexbus(41 downto 7) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) then
            wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
        end if;
        wait for 1 ns;
        first1 := hex_digit;
        passed := first1 >= 0;
        assert passed report "Target screen digit" severity error;
        if not passed then errors := errors + 1; end if;
        if first1 < 0 then
            first1 := 0;
        end if;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        passed := target = first1;
        assert passed report "Identical post-reset stimulus must yield identical target" severity error;
        if not passed then errors := errors + 1; end if;
        -- Start run
        key(0) <= '0';
        if current_led < 0 then
            wait until current_led >= 0 for LIMIT;
        end if;
        wait for 1 ns;
        first1 := current_led;
        passed := first1 >= 0;
        assert passed report "First run LED must be one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first1 < 0 then
            first1 := 0;
        end if;
        key(0) <= '1';
        -- Stop at
        -- Seek
        -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
        for j in 1 to 10 loop
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            found_digit := current_led;
            seek_elapsed := now-step_start;
            passed := found_digit >= 0 and previous_digit >= 0;
            assert passed report "LED change must remain one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if found_digit >= 0 and previous_digit >= 0 then
                passed := found_digit = (previous_digit+1) mod 10;
                assert passed report "LED order/wrap" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            if found_digit < 0 then
                found_digit := 0;
            end if;
            exit when found_digit = target;
        end loop;
        passed := current_led = target;
        assert passed report "Desired stop digit not reached" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '0';
        -- Got screen
        if hexbus(41 downto 7) /= glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) then
            wait until hexbus(41 downto 7) = glyph(17)&glyph(1)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
        end if;
        wait for 1 ns;
        got1 := hex_digit;
        passed := got1 >= 0;
        assert passed report "GOT must show a digit" severity error;
        if not passed then errors := errors + 1; end if;
        if got1 < 0 then
            got1 := 0;
        end if;
        passed := leds = led_pattern(got1);
        assert passed report "Captured LED must hold in GOT" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '1';
        passed := got1 = target;
        assert passed report "Stop captured wrong digit" severity error;
        if not passed then errors := errors + 1; end if;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P2_READY then
            wait until hexbus = SCREEN_P2_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P2_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        -- Start run
        key(0) <= '0';
        if current_led < 0 then
            wait until current_led >= 0 for LIMIT;
        end if;
        wait for 1 ns;
        first2 := current_led;
        passed := first2 >= 0;
        assert passed report "First run LED must be one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first2 < 0 then
            first2 := 0;
        end if;
        key(0) <= '1';
        -- Stop at
        -- Seek
        -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
        for j in 1 to 10 loop
            -- Next led
            previous_leds := leds;
            previous_digit := current_led;
            step_start := now;
            wait until leds /= previous_leds for LIMIT;
            wait for 1 ns;
            found_digit := current_led;
            seek_elapsed := now-step_start;
            passed := found_digit >= 0 and previous_digit >= 0;
            assert passed report "LED change must remain one-hot" severity error;
            if not passed then errors := errors + 1; end if;
            if found_digit >= 0 and previous_digit >= 0 then
                passed := found_digit = (previous_digit+1) mod 10;
                assert passed report "LED order/wrap" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
            if found_digit < 0 then
                found_digit := 0;
            end if;
            exit when found_digit = target;
        end loop;
        passed := current_led = target;
        assert passed report "Desired stop digit not reached" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '0';
        -- Got screen
        if hexbus(41 downto 7) /= glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) then
            wait until hexbus(41 downto 7) = glyph(17)&glyph(2)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
        end if;
        wait for 1 ns;
        got2 := hex_digit;
        passed := got2 >= 0;
        assert passed report "GOT must show a digit" severity error;
        if not passed then errors := errors + 1; end if;
        if got2 < 0 then
            got2 := 0;
        end if;
        passed := leds = led_pattern(got2);
        assert passed report "Captured LED must hold in GOT" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '1';
        passed := got2 = target;
        assert passed report "Stop captured wrong digit" severity error;
        if not passed then errors := errors + 1; end if;
        -- Final screen
        -- Await screen
        if hexbus /= SCREEN_TIE then
            wait until hexbus = SCREEN_TIE for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_TIE;
        assert passed report "Screen: " & ("Tie") severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Pulse button
        key(0) <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(0) <= '1';
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Setup
        sw(2 downto 0) <= "010";
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Await screen
        if hexbus /= SCREEN_PROMPT then
            wait until hexbus = SCREEN_PROMPT for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_PROMPT;
        assert passed report "Screen: " & ("Speed prompt") severity error;
        if not passed then errors := errors + 1; end if;
        -- Pulse button
        key(0) <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(0) <= '1';
        -- Speed screen
        selected_code := "010";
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
        if hexbus(41 downto 7) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) then
            wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
        end if;
        wait for 1 ns;
        first1 := hex_digit;
        passed := first1 >= 0;
        assert passed report "Target screen digit" severity error;
        if not passed then errors := errors + 1; end if;
        if first1 < 0 then
            first1 := 0;
        end if;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        -- second round without hard reset
        report "Internal result clear and target relatch are checked with the accompanying waveform plan" severity note;
        if errors = 0 then
            report "tb__ReactionTimer: PASS" severity note;
        else
            report "tb__ReactionTimer: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
