-- debounce
-- Saturating counter with hysteresis for one signal (from the Debounce mini lab).
-- At 25.175 MHz, WIDTH = 20 gives 2^20 / 25.175 MHz = 41.7 ms.
-- Ports and timing: docs/interfaces.md
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity debounce is
    generic (
        WIDTH : natural := 20
    );
    port (
        clk : in std_logic; --Debounce clock
        d_in : in std_logic; --Active high (1 = pressed), already synced by sync
        d_out : out std_logic
    );
end entity;

architecture arch of debounce is
    signal counter : unsigned(WIDTH - 1 downto 0) := (others => '0'); --Start at 0: not pressed
    signal verdict : std_logic := '0'; --Start not pressed, matches counter at 0
begin
    d_out <= verdict;
    process (clk)
    begin
        if rising_edge(clk) then
            if (d_in = '0') then --released: count down to 0, then output 0 (released)
                if (counter /= 0) then
                    counter <= counter - 1;
                else
                    verdict <= '0';
                end if;
            else --pressed: count up to all ones, then output 1 (pressed)
                if (counter /= (counter'range => '1')) then
                    counter <= counter + 1;
                else
                    verdict <= '1';
                end if;
            end if;
        end if;
    end process;
end architecture;