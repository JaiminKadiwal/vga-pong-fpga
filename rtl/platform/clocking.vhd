--Clocking module, everything runs on 25.175 MHz which is generated from 12 MHz clock
--Wait until clock is stable and lock is high, lock passes through 2 FF for stability
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
library UNISIM;
use UNISIM.VCOMPONENTS.all;

entity clocking is
    port (
        clk_12 : in std_logic; --12Mhz input clock
        clk : out std_logic; -- Output clock 25.175 MHz
        locked : out std_logic
    );
end entity;

architecture arch of clocking is
    signal locked_raw, meta1 : std_logic := '0'; --Metastability on Lock signal
    signal clkfb : std_logic; --Feedback clock
    signal clk_i : std_logic; --25.175 MHz inside this block (an out port can't be read)
begin

    -- MMCM: 12 MHz x 50.875 = 610.5 MHz (VCO), / 24.25 = 25.175 MHz on CLKOUT0.
    -- Only settings that differ from the defaults are listed.
    cmt : MMCME2_BASE generic map(
        CLKFBOUT_MULT_F => 50.875,
        CLKIN1_PERIOD => 83.333, -- 12 MHz input
        CLKOUT0_DIVIDE_F => 24.250,
        REF_JITTER1 => 0.0
        ) port map (
        CLKIN1 => clk_12,
        CLKOUT0 => clk_i,
        CLKFBOUT => clkfb, -- feedback loop: out and straight back in
        CLKFBIN => clkfb,
        LOCKED => locked_raw,
        PWRDWN => '0',
        RST => '0'
    );

    clk <= clk_i;

    process (clk_i) begin
        if rising_edge(clk_i) then
            meta1 <= locked_raw;
            locked <= meta1;
        end if;
    end process;
end architecture;