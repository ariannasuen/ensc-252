-- File: tb_InputTop.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of InputTop.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_InputTop is end tb_InputTop;
architecture test of tb_InputTop is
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

    type binary3_table is array (0 to 7) of std_logic_vector(2 downto 0);
    constant binary3 : binary3_table := (
        "000", "001", "010", "011", "100", "101", "110", "111");

    type led_table is array (0 to 9) of std_logic_vector(9 downto 0);
    constant led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000");

    -- Expected active-low HEX screens (HEX5 through HEX0).
    constant SCREEN_BLANK : std_logic_vector(41 downto 0) := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27);
    constant SCREEN_PROMPT : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23);
    constant SCREEN_ERROR : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18);
    constant SCREEN_EASY : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19);
    constant SCREEN_MEDIUM : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25);
    constant SCREEN_HARD : std_logic_vector(41 downto 0) := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18);
    constant SCREEN_P1_READY : std_logic_vector(41 downto 0) := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
    constant SCREEN_P2_READY : std_logic_vector(41 downto 0) := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22);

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
        variable delta_t : time := 0 ns;
        variable previous_leds : std_logic_vector(9 downto 0);
        variable step_start : time;
        variable previous_digit : integer;
        variable found_digit : integer;
        variable seek_elapsed : time;
        variable selected_code : std_logic_vector(2 downto 0);
        variable expected_screen : std_logic_vector(41 downto 0);
        variable passed : boolean;
    begin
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
        for code in 0 to 7 loop
            if code /= 1 and code /= 2 and code /= 4 then
                sw(2 downto 0) <= binary3(code);
                for clock_cycle in 1 to DB+6 loop
                    wait until clk = '1'; wait for 1 ns;
                end loop;
                -- Pulse button
                key(0) <= '0';
                for clock_cycle in 1 to 5 loop
                    wait until clk = '1'; wait for 1 ns;
                end loop;
                key(0) <= '1';
                -- Await screen
                if hexbus /= SCREEN_ERROR then
                    wait until hexbus = SCREEN_ERROR for LIMIT;
                end if;
                wait for 1 ns;
                passed := hexbus = SCREEN_ERROR;
                assert passed report "Screen: " & ("Invalid code rejected") severity error;
                if not passed then errors := errors + 1; end if;
                for clock_cycle in 1 to DB+6 loop
                    wait until clk = '1'; wait for 1 ns;
                end loop;
            end if;
        end loop;
        sw(2 downto 0) <= "001";
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(0) <= '0';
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
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to DB+10 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        key(0) <= '1';
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        sw(2 downto 0) <= "100";
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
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
        -- Next led
        previous_leds := leds;
        previous_digit := current_led;
        step_start := now;
        wait until leds /= previous_leds for LIMIT;
        wait for 1 ns;
        first2 := current_led;
        delta_t := now-step_start;
        passed := first2 >= 0 and previous_digit >= 0;
        assert passed report "LED change must remain one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first2 >= 0 and previous_digit >= 0 then
            passed := first2 = (previous_digit+1) mod 10;
            assert passed report "LED order/wrap" severity error;
            if not passed then errors := errors + 1; end if;
        end if;
        if first2 < 0 then
            first2 := 0;
        end if;
        -- Next led
        previous_leds := leds;
        previous_digit := current_led;
        step_start := now;
        wait until leds /= previous_leds for LIMIT;
        wait for 1 ns;
        first2 := current_led;
        delta_t := now-step_start;
        passed := first2 >= 0 and previous_digit >= 0;
        assert passed report "LED change must remain one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first2 >= 0 and previous_digit >= 0 then
            passed := first2 = (previous_digit+1) mod 10;
            assert passed report "LED order/wrap" severity error;
            if not passed then errors := errors + 1; end if;
        end if;
        if first2 < 0 then
            first2 := 0;
        end if;
        passed := abs(delta_t-64*PERIOD) <= 2 ns;
        assert passed report "Mid-round speed switch changed timing" severity error;
        if not passed then errors := errors + 1; end if;
        -- Held Stop must not stop P2 automatically.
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
            exit when found_digit = 3;
        end loop;
        passed := current_led = 3;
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
        -- Next led
        previous_leds := leds;
        previous_digit := current_led;
        step_start := now;
        wait until leds /= previous_leds for LIMIT;
        wait for 1 ns;
        first1 := current_led;
        delta_t := now-step_start;
        passed := first1 >= 0 and previous_digit >= 0;
        assert passed report "LED change must remain one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first1 >= 0 and previous_digit >= 0 then
            passed := first1 = (previous_digit+1) mod 10;
            assert passed report "LED order/wrap" severity error;
            if not passed then errors := errors + 1; end if;
        end if;
        if first1 < 0 then
            first1 := 0;
        end if;
        -- Next led
        previous_leds := leds;
        previous_digit := current_led;
        step_start := now;
        wait until leds /= previous_leds for LIMIT;
        wait for 1 ns;
        first1 := current_led;
        delta_t := now-step_start;
        passed := first1 >= 0 and previous_digit >= 0;
        assert passed report "LED change must remain one-hot" severity error;
        if not passed then errors := errors + 1; end if;
        if first1 >= 0 and previous_digit >= 0 then
            passed := first1 = (previous_digit+1) mod 10;
            assert passed report "LED order/wrap" severity error;
            if not passed then errors := errors + 1; end if;
        end if;
        if first1 < 0 then
            first1 := 0;
        end if;
        passed := current_led >= 0;
        assert passed report "Held Stop phantom capture" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '1';
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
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
            exit when found_digit = 4;
        end loop;
        passed := current_led = 4;
        assert passed report "Desired stop digit not reached" severity error;
        if not passed then errors := errors + 1; end if;
        key(1) <= '0';
        wait until clk = '1'; wait for 1 ns;
        key(1) <= '1';
        wait until clk = '1'; wait for 1 ns;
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
        passed := got2 = 4;
        assert passed report "Bouncing Stop capture" severity error;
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
        -- Align raw stop so synchronized stop is accepted on the next tick edge.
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
            exit when found_digit = 5;
        end loop;
        passed := current_led = 5;
        assert passed report "Desired stop digit not reached" severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to 64-4 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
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
        passed := got1 = 5;
        assert passed report "Coincident tick/stop must capture old digit" severity error;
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
        key(1) <= '0';
        key(2) <= '0';
        for clock_cycle in 1 to 5 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        key(1) <= '1';
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        for clock_cycle in 1 to DB+10 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Ready
        -- Await screen
        if hexbus /= SCREEN_P1_READY then
            wait until hexbus = SCREEN_P1_READY for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_P1_READY;
        assert passed report "Screen: " & ("Player ready") severity error;
        if not passed then errors := errors + 1; end if;
        key(2) <= '1';
        for clock_cycle in 1 to DB+6 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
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
        passed := first1 = first2;
        assert passed report "Held soft reset changed start digit" severity error;
        if not passed then errors := errors + 1; end if;
        key(2) <= '0';
        key(3) <= '0';
        for clock_cycle in 1 to 8 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := hexbus = SCREEN_BLANK and leds = "0000000000";
        assert passed report "Hard must beat soft" severity error;
        if not passed then errors := errors + 1; end if;
        key <= "1111";
        for clock_cycle in 1 to DB+8 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Await screen
        if hexbus /= SCREEN_PROMPT then
            wait until hexbus = SCREEN_PROMPT for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_PROMPT;
        assert passed report "Screen: " & ("Reset release") severity error;
        if not passed then errors := errors + 1; end if;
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
        key(1) <= '0';
        key(3) <= '0';
        for clock_cycle in 1 to 8 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := leds = "0000000000" and hexbus = SCREEN_BLANK;
        assert passed report "Hard must beat Stop" severity error;
        if not passed then errors := errors + 1; end if;
        key <= "1111";
        for clock_cycle in 1 to DB+8 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Await screen
        if hexbus /= SCREEN_PROMPT then
            wait until hexbus = SCREEN_PROMPT for LIMIT;
        end if;
        wait for 1 ns;
        passed := hexbus = SCREEN_PROMPT;
        assert passed report "Screen: " & ("Held hard reset release") severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_InputTop: PASS" severity note;
        else
            report "tb_InputTop: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
