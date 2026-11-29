-- File: tb_DisplayLogic.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of DisplayLogic.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_DisplayLogic is end tb_DisplayLogic;
architecture test of tb_DisplayLogic is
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
    signal reset : std_logic := '1';
    signal player, w1, w2, tie, v1, v2, invalid, reject : std_logic := '0';
    signal speed : std_logic_vector(2 downto 0) := "001";
    signal target, p1, p2, code, digit, score1, score2 : std_logic_vector(3 downto 0) := "0000";
    signal h0,h1,h2,h3,h4,h5 : std_logic_vector(6 downto 0);
    signal leds : std_logic_vector(9 downto 0);

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.DisplayLogic port map(clk,reset,player,speed,target,w1,w2,tie,p1,p2,code,digit,
        v1,v2,score1,score2,invalid,reject,h0,h1,h2,h3,h4,h5,leds);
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
        variable saved_leds : std_logic_vector(9 downto 0);
        procedure screen(a,b,c,d,e,f : natural) is
        begin
            cycles;
            check(h5 = glyph(a), "HEX5 mismatch"); check(h4 = glyph(b), "HEX4 mismatch");
            check(h3 = glyph(c), "HEX3 mismatch"); check(h2 = glyph(d), "HEX2 mismatch");
            check(h1 = glyph(e), "HEX1 mismatch"); check(h0 = glyph(f), "HEX0 mismatch");
        end procedure;

    begin
        cycles; screen(27,27,27,27,27,27); check(leds = "0000000000", "Reset LEDs");
        reset <= '0'; cycles; screen(19,17,24,23,23,23);
        invalid <= '1'; reject <= '1'; screen(19,17,24,11,18,18);
        check(leds /= "0000000000", "Missing speed reject LED indication");
        reject <= '0'; cycles; check(leds /= "0000000000", "Error indication must persist");
        invalid <= '0'; screen(19,17,24,23,23,23); check(leds = "0000000000", "Error indication clear");
        code <= "0001"; speed <= "001"; screen(19,17,24,11,10,19);
        speed <= "010"; screen(19,17,24,15,11,25);
        speed <= "100"; screen(19,17,24,26,10,18);
        speed <= "000"; screen(19,17,24,11,18,18); -- expected invalid, not Hard
        code <= "0011"; target <= "0110"; screen(20,10,18,12,24,6);
        code <= "0010"; player <= '0'; screen(17,1,17,14,10,22);
        code <= "0110"; screen(17,1,17,14,10,22);
        for i in 0 to 9 loop
            digit <= std_logic_vector(to_unsigned(i,4)); cycles;
            check(leds = std_logic_vector(to_unsigned(2**i,10)), "One-hot sequence LED");
        end loop;
        code <= "0111"; p1 <= "1001"; v1 <= '1'; screen(17,1,12,16,20,9);
        check(leds = std_logic_vector(to_unsigned(512,10)), "P1 GOT LED must hold");
        v1 <= '0'; screen(17,1,12,16,20,23);
        code <= "0101"; player <= '1'; screen(17,2,17,14,10,22);
        code <= "0100"; digit <= "0011"; screen(17,2,17,14,10,22); check(leds = std_logic_vector(to_unsigned(8,10)), "P2 run LED");
        code <= "1100"; p2 <= "0011"; v2 <= '1'; screen(17,2,12,16,20,3);
        check(leds = std_logic_vector(to_unsigned(8,10)), "P2 GOT LED must hold");
        v2 <= '0'; screen(17,2,12,16,20,23);
        code <= "1101"; w1 <= '1'; screen(17,1,14,21,13,15);
        check(leds /= "0000000000", "Missing winner LEDs"); saved_leds := leds; cycles(3); check(leds = saved_leds, "Winner LEDs changed");
        w1 <= '0'; w2 <= '1'; screen(17,2,14,21,13,15);
        w2 <= '0'; tie <= '1'; screen(17,1,2,20,13,11);
        check(leds /= "0000000000", "Missing tie LEDs"); saved_leds := leds; cycles(3); check(leds = saved_leds, "Tie LEDs changed");
        code <= "0000"; screen(19,17,24,23,23,23); check(leds = "0000000000", "Winner LED clear");
        if errors = 0 then
            report "tb_DisplayLogic: PASS" severity note;
        else
            report "tb_DisplayLogic: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
