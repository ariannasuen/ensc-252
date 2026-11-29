-- File: tb_ClockSpeed.vhd
-- Group: 40
-- Authors: [actual group members who revise and verify this draft]
-- Purpose: Self-checking verification of ClockSpeed.
-- Responsibility: The named authors are responsible for this code
-- and can explain its design, implementation, and verification.
-- Adapted material: ChatGPT-generated testbench draft based on supplied RTL
-- and project test requirements; review and attribution required.
library ieee;
use ieee.std_logic_1164.all;

entity tb_ClockSpeed is end tb_ClockSpeed;
architecture test of tb_ClockSpeed is
    constant PERIOD : time := 20 ns;
    signal clk : std_logic := '0';
    signal finished : boolean := false;
    signal reset : std_logic := '1';
    signal run_en : std_logic := '0';
    signal sel : std_logic_vector(2 downto 0) := "001";
    signal raw_speed, previous, tick : std_logic := '0';

begin
    clk <= not clk after PERIOD/2 when not finished else '0';
    dut : entity work.ClockSpeed generic map (N => 6, easy => 3, medium => 2, hard => 1)
        port map (clk, reset, run_en, sel, raw_speed);
    -- Same edge detector as ReactionTimer; raw_speed is NOT a tick.
    process(clk) begin
        if clk'event and clk = '1' then
            if reset = '1' or run_en = '0' then previous <= '0';
            else previous <= raw_speed; end if;
        end if;
    end process;
    tick <= raw_speed and not previous and run_en;
    stimulus : process
        variable errors : natural := 0;
        variable test_code : std_logic_vector(2 downto 0);
        variable test_interval : positive;
        variable test_speed_last : natural;
        variable test_speed_count : natural;
        variable test_speed_prev_tick : std_logic;
        variable passed : boolean;
    begin
        for clock_cycle in 1 to 2 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        reset <= '0';
        for speed_number in 1 to 4 loop
            case speed_number is
                when 1 =>
                    test_code := "001";
                    test_interval := 16;
                when 2 =>
                    test_code := "010";
                    test_interval := 8;
                when 3 =>
                    test_code := "100";
                    test_interval := 4;
                when others =>
                    test_code := "111";
                    test_interval := 8;
            end case;
            -- Test speed
            test_speed_last := 0;
            test_speed_count := 0;
            test_speed_prev_tick := '0';
            run_en <= '0';
            sel <= test_code;
            for clock_cycle in 1 to 3 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            passed := raw_speed = '0' and tick = '0';
            assert passed report "Disable did not clear" severity error;
            if not passed then errors := errors + 1; end if;
            run_en <= '1';
            for i in 1 to 3*test_interval loop
                wait until clk = '1'; wait for 1 ns;
                passed := not (tick = '1' and test_speed_prev_tick = '1');
                assert passed report "Tick wider than one clock" severity error;
                if not passed then errors := errors + 1; end if;
                if tick = '1' then
                    if test_speed_count = 0 then
                        passed := i = test_interval;
                        assert passed report "First tick must follow full interval (known bit-counter mismatch)" severity error;
                        if not passed then errors := errors + 1; end if;
                    else
                        passed := i-test_speed_last = test_interval;
                        assert passed report "Incorrect recurring interval" severity error;
                        if not passed then errors := errors + 1; end if;
                    end if;
                    test_speed_count := test_speed_count + 1;
                    test_speed_last := i;
                end if;
                test_speed_prev_tick := tick;
            end loop;
            passed := test_speed_count >= 2;
            assert passed report "Missing ticks" severity error;
            if not passed then errors := errors + 1; end if;
            run_en <= '0';
            for clock_cycle in 1 to 3 loop
                wait until clk = '1'; wait for 1 ns;
            end loop;
            passed := raw_speed = '0' and tick = '0';
            assert passed report "Disable/reset counter" severity error;
            if not passed then errors := errors + 1; end if;
        end loop;
        sel <= "001";
        run_en <= '1';
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        reset <= '1';
        wait until clk = '1'; wait for 1 ns;
        passed := raw_speed = '0' and tick = '0';
        assert passed report "Mid-count reset" severity error;
        if not passed then errors := errors + 1; end if;
        reset <= '0';
        run_en <= '0';
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        -- Test speed
        test_speed_last := 0;
        test_speed_count := 0;
        test_speed_prev_tick := '0';
        run_en <= '0';
        sel <= "001";
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := raw_speed = '0' and tick = '0';
        assert passed report "Disable did not clear" severity error;
        if not passed then errors := errors + 1; end if;
        run_en <= '1';
        for i in 1 to 3*16 loop
            wait until clk = '1'; wait for 1 ns;
            passed := not (tick = '1' and test_speed_prev_tick = '1');
            assert passed report "Tick wider than one clock" severity error;
            if not passed then errors := errors + 1; end if;
            if tick = '1' then
                if test_speed_count = 0 then
                    passed := i = 16;
                    assert passed report "First tick must follow full interval (known bit-counter mismatch)" severity error;
                    if not passed then errors := errors + 1; end if;
                else
                    passed := i-test_speed_last = 16;
                    assert passed report "Incorrect recurring interval" severity error;
                    if not passed then errors := errors + 1; end if;
                end if;
                test_speed_count := test_speed_count + 1;
                test_speed_last := i;
            end if;
            test_speed_prev_tick := tick;
        end loop;
        passed := test_speed_count >= 2;
        assert passed report "Missing ticks" severity error;
        if not passed then errors := errors + 1; end if;
        run_en <= '0';
        for clock_cycle in 1 to 3 loop
            wait until clk = '1'; wait for 1 ns;
        end loop;
        passed := raw_speed = '0' and tick = '0';
        assert passed report "Disable/reset counter" severity error;
        if not passed then errors := errors + 1; end if;
        if errors = 0 then
            report "tb_ClockSpeed: PASS" severity note;
        else
            report "tb_ClockSpeed: FAIL, " & integer'image(errors) & " checks failed" severity error;
        end if;
        finished <= true;
        wait;
    end process;
end test;
