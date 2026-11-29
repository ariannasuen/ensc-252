-- File: tb_SegDecoder.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of SegDecoder.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_SegDecoder is end tb_SegDecoder;
architecture test of tb_SegDecoder is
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
    signal d : std_logic_vector(4 downto 0) := "00000";
    signal y : std_logic_vector(6 downto 0);

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.SegDecoder port map(d,y);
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

    begin
        for i in 0 to 31 loop
            d <= std_logic_vector(to_unsigned(i,5)); wait for 20 ns;
            check(y = glyph(i), "Glyph code " & integer'image(i) & " mismatch");
        end loop;
        report "M has no code assigned; select and document an encoding before adding its assertion" severity warning;
        if errors = 0 then
            report "tb_SegDecoder: PASS" severity note;
        else
            report "tb_SegDecoder: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
