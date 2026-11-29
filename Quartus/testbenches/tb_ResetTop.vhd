-- File: tb_ResetTop.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of ResetTop.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ResetTop is end tb_ResetTop;
architecture test of tb_ResetTop is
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

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.ReactionTimer
        generic map (EASYSPEED => EASY_BIT, MEDIUMSPEED => MED_BIT, HARDSPEED => HARD_BIT,
                     DEBOUNCE => DB, HOLDCYCLES => HC, LFSRSEED => x"ACE1")
        port map (CLOCK_50 => clk, KEY => key, SW => sw, LEDR => leds,
                  HEX0 => h0, HEX1 => h1, HEX2 => h2, HEX3 => h3, HEX4 => h4, HEX5 => h5);
    hexbus <= h5 & h4 & h3 & h2 & h1 & h0;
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

    begin
        hard_reset; setup("001",target); start_run(first1);
        seek((first1+3) mod 10); pulse_button(2); ready(1); cycles(DB+5); start_run(first2);
        check(first1 = first2, "P1 soft reset changed start digit");
        stop_at(1,target,got1);
        -- Soft reset from the GOT screen, then repeat the turn.
        pulse_button(2); ready(1); cycles(DB+6); start_run(first2);
        check(first2 = first1, "P1 RESULT soft reset changed start digit");
        stop_at(1,target,got1); ready(2); start_run(first2);
        check(first2 = first1, "P2 start digit"); seek((first2+2) mod 10);
        pulse_button(2); ready(2); cycles(DB+6); start_run(first2);
        check(first2 = first1, "P2 soft reset changed start digit");
        stop_at(2,target,got2); pulse_button(2); ready(2); cycles(DB+6); start_run(first2);
        check(first2 = first1, "P2 RESULT soft reset start digit");
        stop_at(2,target,got2); final_screen(0); pulse_button(2); final_screen(0);
        hard_reset; await_screen(scr(19,17,24,23,23,23), "Hard reset from final");
        pulse_button(2); await_screen(scr(19,17,24,23,23,23), "Soft reset ignored in setup");
        hard_reset; sw(2 downto 0) <= "001"; cycles(DB+6); pulse_button(0); speed_screen("001");
        pulse_button(2); speed_screen("001");
        wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
        pulse_button(2); check(hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24), "Soft reset ignored during target screen");
        ready(1);
        -- Reset in setup announcement, target, ready and run/result phases.
        for phase in 1 to 8 loop
            hard_reset; sw(2 downto 0) <= "001"; cycles(DB+6); pulse_button(0); speed_screen("001");
            if phase >= 2 then
                wait until hexbus(41 downto 7) = glyph(20)&glyph(10)&glyph(18)&glyph(12)&glyph(24) for LIMIT;
                wait for 1 ns; check(digit_of(h0) >= 0, "Target phase");
            end if;
            if phase >= 3 then ready(1); end if;
            if phase >= 4 then start_run(first1); end if;
            if phase >= 5 then seek(3); key(1) <= '0'; got_screen(1,got1); key(1) <= '1'; end if;
            if phase >= 6 then ready(2); end if;
            if phase >= 7 then start_run(first2); end if;
            if phase >= 8 then seek(4); key(1) <= '0'; got_screen(2,got2); key(1) <= '1'; end if;
            hard_reset; await_screen(scr(19,17,24,23,23,23), "Hard reset from phase " & integer'image(phase));
        end loop;
        if errors = 0 then
            report "tb_ResetTop: PASS" severity note;
        else
            report "tb_ResetTop: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
