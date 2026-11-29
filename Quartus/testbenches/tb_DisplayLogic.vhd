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
    signal hexbus : std_logic_vector(41 downto 0);

    type binary4_table is array (0 to 15) of std_logic_vector(3 downto 0);
    constant binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111");

    type led_table is array (0 to 9) of std_logic_vector(9 downto 0);
    constant led_pattern : led_table := (
        "0000000001", "0000000010", "0000000100", "0000001000", "0000010000", "0000100000", "0001000000", "0010000000", "0100000000", "1000000000");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.DisplayLogic port map(clk,reset,player,speed,target,w1,w2,tie,p1,p2,code,digit,
        v1,v2,score1,score2,invalid,reject,h0,h1,h2,h3,h4,h5,leds);
    hexbus <= h5 & h4 & h3 & h2 & h1 & h0;
    stimulus : process
        variable errors : natural := 0;
        variable expected_hex : std_logic_vector(41 downto 0);
        variable saved_leds : std_logic_vector(9 downto 0);
        variable passed : boolean;
    begin
        -- Test fixed screens and the variable target/result positions.
        -- glyph indexes use the SegDecoder code table above.
        for screen in 0 to 20 loop
            case screen is
                when 0 => -- Hard reset
                    reset <= '1';
                    expected_hex := glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27) & glyph(27);
                when 1 => -- Speed prompt
                    reset <= '0'; code <= "0000";
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23);
                when 2 | 3 => -- Reject and persistent error
                    invalid <= '1';
                    if screen = 2 then reject <= '1'; else reject <= '0'; end if;
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18);
                when 4 => -- Error clears
                    invalid <= '0'; reject <= '0';
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23);
                when 5 => -- Easy
                    code <= "0001"; speed <= "001";
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(10) & glyph(19);
                when 6 => -- Medium
                    speed <= "010";
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(15) & glyph(11) & glyph(25);
                when 7 => -- Hard
                    speed <= "100";
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(26) & glyph(10) & glyph(18);
                when 8 => -- Invalid confirmed speed should indicate error
                    speed <= "000";
                    expected_hex := glyph(19) & glyph(17) & glyph(24) & glyph(11) & glyph(18) & glyph(18);
                when 9 => -- Target 6
                    code <= "0011"; target <= "0110";
                    expected_hex := glyph(20) & glyph(10) & glyph(18) & glyph(12) & glyph(24) & glyph(6);
                when 10 => -- P1 ready
                    code <= "0010"; player <= '0';
                    expected_hex := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
                when 11 => -- P1 running
                    code <= "0110";
                    expected_hex := glyph(17) & glyph(1) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
                when 12 | 13 => -- P1 result / invalid result
                    code <= "0111"; p1 <= "1001";
                    if screen = 12 then
                        v1 <= '1';
                        expected_hex := glyph(17) & glyph(1) & glyph(12) & glyph(16) & glyph(20) & glyph(9);
                    else
                        v1 <= '0';
                        expected_hex := glyph(17) & glyph(1) & glyph(12) & glyph(16) & glyph(20) & glyph(23);
                    end if;
                when 14 => -- P2 ready
                    code <= "0101"; player <= '1';
                    expected_hex := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
                when 15 => -- P2 run
                    code <= "0100"; digit <= "0011";
                    expected_hex := glyph(17) & glyph(2) & glyph(17) & glyph(14) & glyph(10) & glyph(22);
                when 16 | 17 => -- P2 result / invalid result
                    code <= "1100"; p2 <= "0011";
                    if screen = 16 then
                        v2 <= '1';
                        expected_hex := glyph(17) & glyph(2) & glyph(12) & glyph(16) & glyph(20) & glyph(3);
                    else
                        v2 <= '0';
                        expected_hex := glyph(17) & glyph(2) & glyph(12) & glyph(16) & glyph(20) & glyph(23);
                    end if;
                when 18 => -- P1 winner
                    code <= "1101"; w1 <= '1';
                    expected_hex := glyph(17) & glyph(1) & glyph(14) & glyph(21) & glyph(13) & glyph(15);
                when 19 => -- P2 winner
                    w1 <= '0'; w2 <= '1';
                    expected_hex := glyph(17) & glyph(2) & glyph(14) & glyph(21) & glyph(13) & glyph(15);
                when others => -- Tie
                    w2 <= '0'; tie <= '1';
                    expected_hex := glyph(17) & glyph(1) & glyph(2) & glyph(20) & glyph(13) & glyph(11);
            end case;

            wait until clk = '1'; wait for 1 ns;
            passed := hexbus = expected_hex;
            assert passed report "HEX5..HEX0 mismatch, screen " & integer'image(screen) severity error;
            if not passed then errors := errors + 1; end if;

            -- Test the 10 LEDs during P1 RUN.
            if screen = 11 then
                for d in 0 to 9 loop
                    digit <= binary4(d);
                    wait until clk = '1'; wait for 1 ns;
                    passed := leds = led_pattern(d);
                    assert passed report "Incorrect one-hot sequence LED" severity error;
                    if not passed then errors := errors + 1; end if;
                end loop;
            end if;
            case screen is
                when 0 | 4 => passed := leds = "0000000000";
                when 2 | 3 | 18 | 19 | 20 => passed := leds /= "0000000000";
                when 12 => passed := leds = "1000000000";
                when 15 | 16 => passed := leds = "0000001000";
                when others => passed := true;
            end case;
            assert passed report "LED indication incorrect, screen " & integer'image(screen) severity error;
            if not passed then errors := errors + 1; end if;
            if screen = 18 or screen = 19 or screen = 20 then
                saved_leds := leds;
                wait for 3 * PERIOD;
                passed := leds = saved_leds;
                assert passed report "Winner/tie LEDs did not hold" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
        end loop;
        code <= "0000";
        wait until clk = '1'; wait for 1 ns;
        passed := leds = "0000000000" and
                  hexbus = (glyph(19) & glyph(17) & glyph(24) & glyph(23) & glyph(23) & glyph(23));
        assert passed report "Leaving comparison must clear winner indication" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_DisplayLogic: PASS" severity note;
        else
            report "tb_DisplayLogic: FAIL" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
