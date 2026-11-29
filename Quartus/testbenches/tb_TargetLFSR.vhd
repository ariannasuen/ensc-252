-- File: tb_TargetLFSR.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of TargetLFSR.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_TargetLFSR is end tb_TargetLFSR;
architecture test of tb_TargetLFSR is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    constant seed : std_logic_vector(15 downto 0) := x"ACE1";
    signal reset : std_logic := '1';
    signal latch_en : std_logic := '0';
    signal target, startdigit, badtarget, badstart : std_logic_vector(3 downto 0);

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.TargetLFSR generic map (SEED => seed)
        port map (clk, reset, latch_en, target, startdigit);
    -- XNOR locks at all ones, not all zeros. Test an invalid seed separately.
    bad_seed : entity work.TargetLFSR generic map (SEED => x"FFFF")
        port map (clk, reset, latch_en, badtarget, badstart);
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
        type hist_t is array(1 to 1000) of std_logic_vector(7 downto 0);
        type seen_t is array(0 to 9) of boolean;
        variable history : hist_t;
        variable seen : seen_t := (others => false);
        variable model : std_logic_vector(15 downto 0);
        variable tr, sr, oldt, olds : natural;
        variable recovered : boolean := false;
        procedure advance_model is
            variable a,b : natural;
        begin
            a := to_integer(unsigned(model(3 downto 0)));
            b := to_integer(unsigned(model(7 downto 4)));
            if a <= 9 then tr := a; end if;
            if b <= 9 then sr := b; end if;
            if model = x"FFFF" then model := seed;
            else model := model(14 downto 0) & not(model(15) xor model(13) xor model(12) xor model(10)); end if;
        end procedure;

    begin
        for pass in 1 to 2 loop
            reset <= '1'; latch_en <= '0'; cycles; reset <= '0';
            check(target = "0000" and startdigit = "0000", "Reset clears outputs");
            model := seed; tr := 0; sr := 0; oldt := 0; olds := 0;
            for j in 1 to 1000 loop
                for k in 1 to 3 loop
                    advance_model; cycles;
                    check(target = std_logic_vector(to_unsigned(oldt,4)) and startdigit = std_logic_vector(to_unsigned(olds,4)), "Outputs changed without latch");
                end loop;
                latch_en <= '1'; cycles; latch_en <= '0';
                check(target = std_logic_vector(to_unsigned(tr,4)) and startdigit = std_logic_vector(to_unsigned(sr,4)), "XNOR reference mismatch");
                oldt := tr; olds := sr; seen(tr) := true;
                if pass = 1 then history(j) := target & startdigit;
                else check(history(j) = target & startdigit, "Reset replay mismatch"); end if;
                if badtarget /= "0000" or badstart /= "0000" then recovered := true; end if;
            end loop;
        end loop;
        for i in 0 to 9 loop check(seen(i), "Target missing: " & integer'image(i)); end loop;
        check(recovered, "All-ones seed does not recover to useful output (known RTL limitation)");
        -- Model period test, with output comparisons on periodic latch cycles.
        reset <= '1'; cycles; reset <= '0'; model := seed; tr := 0; sr := 0;
        for j in 1 to 65535 loop
            advance_model; cycles;
            check(model /= x"FFFF", "Reference entered XNOR lock state");
            if j mod 64 = 0 or j = 65535 then
                latch_en <= '1'; cycles; latch_en <= '0';
                check(target = std_logic_vector(to_unsigned(tr,4)) and startdigit = std_logic_vector(to_unsigned(sr,4)), "Long-run output mismatch");
            end if;
        end loop;
        check(model = seed, "Reference period must be 65535 advances");
        if errors = 0 then
            report "tb_TargetLFSR: PASS" severity note;
        else
            report "tb_TargetLFSR: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
