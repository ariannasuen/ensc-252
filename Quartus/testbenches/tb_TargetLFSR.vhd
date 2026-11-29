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

entity tb_TargetLFSR is end tb_TargetLFSR;
architecture test of tb_TargetLFSR is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    constant seed : std_logic_vector(15 downto 0) := x"ACE1";
    signal reset : std_logic := '1';
    signal latch_en : std_logic := '0';
    signal target, startdigit, badtarget, badstart : std_logic_vector(3 downto 0);

    type binary4_table is array (0 to 15) of std_logic_vector(3 downto 0);
    constant binary4 : binary4_table := (
        "0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111",
        "1000", "1001", "1010", "1011", "1100", "1101", "1110", "1111");

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.TargetLFSR generic map (SEED => seed)
        port map (clk, reset, latch_en, target, startdigit);
    -- XNOR locks at all ones, not all zeros. Test an invalid seed separately.
    bad_seed : entity work.TargetLFSR generic map (SEED => x"FFFF")
        port map (clk, reset, latch_en, badtarget, badstart);
    stimulus : process
        variable errors : natural := 0;
        type hist_t is array(1 to 1000) of std_logic_vector(7 downto 0);
        type seen_t is array(0 to 9) of boolean;
        variable history : hist_t;
        variable seen : seen_t := (others => false);
        variable model : std_logic_vector(15 downto 0);
        variable tr, sr, oldt, olds : natural;
        variable recovered : boolean := false;
        variable passed : boolean;
    begin
        for pass in 1 to 2 loop
            reset <= '1';
            latch_en <= '0';
            wait until clk = '1'; wait for 1 ns;
            reset <= '0';
            passed := target = "0000" and startdigit = "0000";
            assert passed report "Reset clears outputs" severity error;
            if not passed then errors := errors + 1; end if;
            model := seed;
            tr := 0;
            sr := 0;
            oldt := 0;
            olds := 0;
            for j in 1 to 1000 loop
                for k in 1 to 3 loop
                    -- Advance model
                    for digit_index in 0 to 9 loop
                        if model(3 downto 0) = binary4(digit_index) then
                            tr := digit_index;
                        end if;
                        if model(7 downto 4) = binary4(digit_index) then
                            sr := digit_index;
                        end if;
                    end loop;
                    if model = x"FFFF" then
                        model := seed;
                    else
                        model := model(14 downto 0) & not(model(15) xor model(13) xor model(12) xor model(10));
                    end if;
                    wait until clk = '1'; wait for 1 ns;
                    passed := target = binary4(oldt) and startdigit = binary4(olds);
                    assert passed report "Outputs changed without latch" severity error;
                    if not passed then errors := errors + 1; end if;
                end loop;
                latch_en <= '1';
                wait until clk = '1'; wait for 1 ns;
                latch_en <= '0';
                passed := target = binary4(tr) and startdigit = binary4(sr);
                assert passed report "XNOR reference mismatch" severity error;
                if not passed then errors := errors + 1; end if;
                oldt := tr;
                olds := sr;
                seen(tr) := true;
                if pass = 1 then
                    history(j) := target & startdigit;
                else
                    passed := history(j) = target & startdigit;
                    assert passed report "Reset replay mismatch" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;
                if badtarget /= "0000" or badstart /= "0000" then
                    recovered := true;
                end if;
            end loop;
        end loop;
        for i in 0 to 9 loop
            passed := seen(i);
            assert passed report "Target missing: " & integer'image(i) severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        passed := recovered;
        assert passed report "All-ones seed does not recover to useful output (known RTL limitation)" severity error;
        if not passed then errors := errors + 1; end if;
        -- Model period test, with output comparisons on periodic latch cycles.
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        reset <= '0';
        model := seed;
        tr := 0;
        sr := 0;
        for j in 1 to 65535 loop
            -- Advance model
            for digit_index in 0 to 9 loop
                if model(3 downto 0) = binary4(digit_index) then
                    tr := digit_index;
                end if;
                if model(7 downto 4) = binary4(digit_index) then
                    sr := digit_index;
                end if;
            end loop;
            if model = x"FFFF" then
                model := seed;
            else
                model := model(14 downto 0) & not(model(15) xor model(13) xor model(12) xor model(10));
            end if;
            wait until clk = '1'; wait for 1 ns;
            passed := model /= x"FFFF";
            assert passed report "Reference entered XNOR lock state" severity error;
            if not passed then errors := errors + 1; end if;
            if j mod 64 = 0 or j = 65535 then
                latch_en <= '1';
                wait until clk = '1'; wait for 1 ns;
                latch_en <= '0';
                passed := target = binary4(tr) and startdigit = binary4(sr);
                assert passed report "Long-run output mismatch" severity error;
                if not passed then errors := errors + 1; end if;
            end if;
        end loop;
        passed := model = seed;
        assert passed report "Reference period must be 65535 advances" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_TargetLFSR: PASS" severity note;
        else
            report "tb_TargetLFSR: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
