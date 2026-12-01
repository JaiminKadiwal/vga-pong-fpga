-- vga_timing
-- 640 x 480 at 60 Hz timing on the 25.175 MHz pixel clock.
--   Line: 800 pixels. Visible 0 to 639, hsync low 656 to 751.
--   Frame: 525 lines. Visible 0 to 479, vsync low 490 to 491.
-- h and v are the real counters. Every output is computed from the same h and v on the same clock, so hcount, vcount, hsync, vsync and blank all describe the same pixel (one clock behind h and v, all together).
-- frame_tick: one clock pulse at the start of line 480, the start of blanking.
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity vga_timing is
    port (
        clk : in std_logic;
        hcount, vcount : out unsigned(9 downto 0);
        hsync, vsync, blank, frame_tick : out std_logic
    );
end entity;

architecture arch of vga_timing is
    signal h, v : unsigned(9 downto 0) := (others => '0'); -- the real counters
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- Count pixels and lines
            if h = 799 then
                h <= (others => '0');
                if v = 524 then
                    v <= (others => '0');
                else
                    v <= v + 1;
                end if;
            else
                h <= h + 1;
            end if;

            -- Outputs, all from the same h and v
            hcount <= h;
            vcount <= v;

            if (h >= 656) and (h <= 751) then
                hsync <= '0';
            else
                hsync <= '1';
            end if;

            if (v >= 490) and (v <= 491) then
                vsync <= '0';
            else
                vsync <= '1';
            end if;

            if (h >= 640) or (v >= 480) then
                blank <= '1';
            else
                blank <= '0';
            end if;

            if (h = 0) and (v = 480) then
                frame_tick <= '1';
            else
                frame_tick <= '0';
            end if;
        end if;
    end process;
end architecture;