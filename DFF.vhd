-- File: DFF.vhd
-- Group: 40
-- Author(s) : Vijeta Dhalla, 301644330
-- Purpose: 
-- Responsibility: Vijeta Dhalla, 301644330
-- Adapted Material: 

LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.numeric_std.all;

ENTITY DFF IS
    GENERIC (
        INIT_VAL : STD_LOGIC := '0'
    );
    PORT (
        D   : IN  STD_LOGIC;
        clk : IN  STD_LOGIC;
        rst : IN  STD_LOGIC; -- Active-high synchronous reset
        en  : IN  STD_LOGIC; -- Clock enable
        Q   : OUT STD_LOGIC := INIT_VAL
    );
END DFF;

ARCHITECTURE Behavioral OF DFF IS
BEGIN
    PROCESS(clk)
    BEGIN
        IF rising_edge(clk) THEN
            IF rst = '1' THEN
                Q <= INIT_VAL;
            ELSIF en = '1' THEN
                Q <= D;
            END IF;
        END IF;
    END PROCESS;
END Behavioral;