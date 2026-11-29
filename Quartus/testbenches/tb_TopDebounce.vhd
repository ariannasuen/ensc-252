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
use ieee.numeric_std.all;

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
    function scr(a,b,c,d,e,f : natural) return std_logic_vector is
    begin return glyph(a)&glyph(b)&glyph(c)&glyph(d)&glyph(e)&glyph(f); end function;
    function digit_of(h : std_logic_vector(6 downto 0)) return integer is
    begin
        for i in 0 to 9 loop if h = glyph(i) then return i; end if; end loop;
        return -1;
    end function;
    function led_digit(l : std_logic_vector(9 downto 0)) return integer is
    begin
        for i in 0 to 9 loop
            if l = std_logic_vector(to_unsigned(2**i,10)) then return i; end if;
        end loop;
        return -1;
    end function;
    signal debounce_reset : std_logic := '1';
    signal debounce_raw : std_logic := '1';
    signal debounce_pulse : std_logic;

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.ReactionTimer
        generic map (EASYSPEED => EASY_BIT, MEDIUMSPEED => MED_BIT, HARDSPEED => HARD_BIT,
                     DEBOUNCE => DB, HOLDCYCLES => HC, LFSRSEED => x"ACE1")
        port map (CLOCK_50 => clk, KEY => key, SW => sw, LEDR => leds,
                  HEX0 => h0, HEX1 => h1, HEX2 => h2, HEX3 => h3, HEX4 => h4, HEX5 => h5);
    hexbus <= h5 & h4 & h3 & h2 & h1 & h0;
    debounce_probe : entity work.SyncInput generic map (true, DB)
        port map (clk, debounce_reset, debounce_raw, debounce_pulse);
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
        variable target, first1, first2, got1, got2, far_digit : integer := 0;
        variable dt_easy, dt_med, dt_hard, timestamp, delta_t : time := 0 ns;
        variable old_led : std_logic_vector(9 downto 0);
        procedure await_screen(expected : std_logic_vector(41 downto 0); label_text : string) is
        begin
            if hexbus /= expected then wait until hexbus = expected for LIMIT; end if;
            wait for 1 ns;
            check(hexbus = expected, "Screen: " & label_text);
        end procedure;
        procedure ready(player : positive) is
        begin await_screen(scr(17,player,17,14,10,22), "Player ready"); end procedure;
        procedure pulse_button(n : natural) is
        begin key(n) <= '0'; cycles(5); key(n) <= '1'; end procedure;
        procedure hard_reset is
        begin
            key <= "0111"; cycles(5);
            check(hexbus = scr(27,27,27,27,27,27), "Hard reset blanks displays while held");
            check(leds = "0000000000", "Hard reset LEDs");
            key <= "1111"; cycles(DB+8);
        end procedure;
        procedure speed_screen(code : std_logic_vector(2 downto 0)) is
        begin
            case code is
                when "001" => await_screen(scr(19,17,24,11,10,19), "Easy");
                when "010" => await_screen(scr(19,17,24,15,11,25), "Medium");
                when "100" => await_screen(scr(19,17,24,26,10,18), "Hard");
                when others => check(false, "Unexpected test speed");
            end case;
        end procedure;
        procedure setup(code : std_logic_vector(2 downto 0); variable t : out integer) is
        begin
            sw(2 downto 0) <= code; cycles(DB+6);
            await_screen(scr(19,17,24,23,23,23), "Speed prompt");
            pulse_button(0); speed_screen(code);
            if hexbus(41 downto 7) /= glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) then
                wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
            end if;
            wait for 1 ns;
            t := digit_of(h0); check(t >= 0, "Target screen digit");
            if t < 0 then t := 0; end if;
            ready(1);
        end procedure;
        procedure start_run(variable first : out integer) is
        begin
            key(0) <= '0';
            if led_digit(leds) < 0 then wait until led_digit(leds) >= 0 for LIMIT; end if;
            wait for 1 ns;
            first := led_digit(leds); check(first >= 0, "First run LED must be one-hot");
            if first < 0 then first := 0; end if;
            key(0) <= '1';
        end procedure;
        procedure next_led(variable d : out integer; variable elapsed : out time) is
            variable before : std_logic_vector(9 downto 0);
            variable t : time;
            variable old : integer;
        begin
            before := leds; old := led_digit(before); t := now;
            wait until leds /= before for LIMIT; wait for 1 ns;
            d := led_digit(leds); elapsed := now-t;
            check(d >= 0 and old >= 0, "LED change must remain one-hot");
            if d >= 0 and old >= 0 then check(d = (old+1) mod 10, "LED order/wrap"); end if;
            if d < 0 then d := 0; end if;
        end procedure;
        procedure seek(wanted : natural) is
            variable d : integer;
            variable e : time;
        begin
            -- Always enter the desired digit on a fresh tick, ensuring time for Stop synchronization.
            for j in 1 to 10 loop
                next_led(d,e); exit when d = wanted;
            end loop;
            check(led_digit(leds) = wanted, "Desired stop digit not reached");
        end procedure;
        procedure got_screen(player : positive; variable result_digit : out integer) is
        begin
            if hexbus(41 downto 7) /= glyph(17)&glyph(player)&glyph(12)&glyph(16)&glyph(20) then
                wait until hexbus(41 downto 7) = glyph(17)&glyph(player)&glyph(12)&glyph(16)&glyph(20) for LIMIT;
            end if;
            wait for 1 ns;
            result_digit := digit_of(h0); check(result_digit >= 0, "GOT must show a digit");
            if result_digit < 0 then result_digit := 0; end if;
            check(leds = std_logic_vector(to_unsigned(2**result_digit,10)), "Captured LED must hold in GOT");
        end procedure;
        procedure stop_at(player : positive; wanted : natural; variable result_digit : out integer) is
        begin
            seek(wanted); key(1) <= '0'; got_screen(player,result_digit); key(1) <= '1';
            check(result_digit = wanted, "Stop captured wrong digit");
        end procedure;
        procedure final_screen(expected : natural) is
        begin
            case expected is
                when 1 => await_screen(scr(17,1,14,21,13,15), "P1 winner");
                when 2 => await_screen(scr(17,2,14,21,13,15), "P2 winner");
                when others => await_screen(scr(17,1,2,20,13,11), "Tie");
            end case;
        end procedure;
        procedure real_speed(code : std_logic_vector(2 downto 0); expected : time) is
            variable t, d, start_value : integer;
            variable begin_hold, end_hold, first_step, recurring, raw_time : time;
        begin
            hard_reset; sw(2 downto 0) <= code; cycles(DB+6); pulse_button(0);
            speed_screen(code); begin_hold := now;
            wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
            wait for 1 ns; end_hold := now;
            report "Visible announcement interval: " & time'image(end_hold-begin_hold) severity note;
            -- Registered timer/FSM/display can introduce one extra edge.
            check(abs((end_hold-begin_hold)-HC*PERIOD) <= PERIOD, "Announcement duration differs by more than pipeline clock");
            t := digit_of(h0); check(t >= 0, "Real target screen"); ready(1); start_run(start_value);
            next_led(d,first_step); next_led(d,recurring);
            report "First step: " & time'image(first_step) & "; recurring: " & time'image(recurring) severity note;
            check(abs(recurring-expected) <= 2 ns, "Chosen real step spacing");
            check(abs(first_step-expected) <= 2 ns, "First interval should be full length");
            -- Stop immediately after a fresh LED update, not near a tick.
            raw_time := now; key(1) <= '0'; got_screen(1,t); key(1) <= '1';
            check(t = d, "Real stop digit");
            report "Raw Stop to visible GOT: " & time'image(now-raw_time) & "; inspect P1valid one edge earlier" severity note;
            check(abs((now-raw_time)-5*PERIOD) <= 2 ns, "Raw Stop to GOT latency (expected 5 sampled edges)");
        end procedure;

    begin
        -- Separate real-window probe: press immediately after 2-FF synchronization,
        -- require a full stable RELEASE window before rearm.
        cycles(2); debounce_reset <= '0'; cycles(DB+4);
        debounce_raw <= '0'; cycles(3); check(debounce_pulse = '1', "Real press latency");
        cycles; check(debounce_pulse = '0', "One clock pulse");
        debounce_raw <= '1'; cycles(DB-5); debounce_raw <= '0'; cycles(5);
        check(debounce_pulse = '0', "Short release should not rearm");
        debounce_raw <= '1'; cycles(DB+3); debounce_raw <= '0'; cycles(3);
        check(debounce_pulse = '1', "Full 10ms stable release rearms");
        debounce_raw <= '1';
        real_speed("001", 671088640 ns); real_speed("010",335544320 ns); real_speed("100",167772160 ns);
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
