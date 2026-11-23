-- File: LFSR.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: 
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: 

LIBRARY ieee ;
USE ieee.std_logic_1164.all ;
USE ieee.numeric_std.all ;

-- 4-bit XNOR LFSR generating pseudo-random numbers in 0..9
entity lfsr_0_to_9 is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic; -- Active-high synchronous reset
        enable   : in  std_logic; -- Advance LFSR when '1'
        rand_num : out integer range 0 to 9;
        valid    : out std_logic  -- '1' when current LFSR state is in 0..9
    );
end entity lfsr_0_to_9;

architecture structural of lfsr_0_to_9 is
    -- Reset seed is "0001" (decimal 1), avoiding the XNOR lock-up state "1111" (15).
    -- Maximal-length 4-bit XNOR feedback taps at bits 3 and 2 cycle through 0..14.
    signal q_vec    : std_logic_vector(3 downto 0);
    signal d_vec    : std_logic_vector(3 downto 0);
    signal xnor_fb  : std_logic;
    signal lfsr_val : integer range 0 to 15;
begin
    -- XNOR feedback from taps q_vec(3) and q_vec(2)
    xnor_fb <= not (q_vec(3) xor q_vec(2));

    -- Shift chain: feedback enters bit 0, shifting up toward bit 3
    d_vec(0) <= xnor_fb;
    d_vec(1) <= q_vec(0);
    d_vec(2) <= q_vec(1);
    d_vec(3) <= q_vec(2);

    -- Instantiate 4 D flip-flops; bit 0 resets to '1', bits 1..3 reset to '0'
    gen_dffs : for i in 0 to 3 generate
        gen_lsb : if i = 0 generate
            dff_lsb : entity work.DFF
                generic map (
                    INIT_VAL => '1'
                )
                port map (
                    D   => d_vec(i),
                    clk => clk,
                    rst => rst,
                    en  => enable,
                    Q   => q_vec(i)
                );
        end generate gen_lsb;

        gen_upper : if i > 0 generate
            dff_upper : entity work.DFF
                generic map (
                    INIT_VAL => '0'
                )
                port map (
                    D   => d_vec(i),
                    clk => clk,
                    rst => rst,
                    en  => enable,
                    Q   => q_vec(i)
                );
        end generate gen_upper;
    end generate gen_dffs;

    lfsr_val <= to_integer(unsigned(q_vec));

    -- Present digits 0..9; deassert valid on skip states 10..14 or when disabled
    process (lfsr_val, enable, rst)
    begin
        if rst = '1' then
            rand_num <= 0;
            valid    <= '0';
        elsif enable = '1' and lfsr_val <= 9 then
            rand_num <= lfsr_val;
            valid    <= '1';
        else
            rand_num <= 0;
            valid    <= '0';
        end if;
    end process;
end architecture structural;