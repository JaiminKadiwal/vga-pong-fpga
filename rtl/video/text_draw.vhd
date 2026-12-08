-- text_draw
-- One line of text at a fixed place and scale. Counters follow the beam (no dividers):
-- sub counts pixels inside one font dot, col the font column (5 = gap), letter which letter.
-- Rows step the same way, once per line. lit is 1 clock behind hcount/vcount.
-- Design: docs/renderer.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.graphics_pkg.all;
use work.screen_config_pkg.all; --CHAR_PITCH, CHAR_GAP

entity text_draw is
    generic (
        X : integer; --left edge
        Y : integer; --top edge
        SCALE : integer; --screen pixels per font dot
        LEN : integer --letters in the message
    );
    port (
        clk : in std_logic;
        hcount, vcount : in unsigned(9 downto 0);
        msg : in message_t(0 to LEN-1); --constant text, or digits that change
        lit : out std_logic --this pixel is a lit font dot
    );
end entity;

architecture arch of text_draw is
    constant W : integer := (LEN * CHAR_PITCH - CHAR_GAP) * SCALE;
    constant H : integer := CHAR_HEIGHT * SCALE;

    -- Where the last pixel was in the text (registered) and where this one is
    signal sub_r, sub_c : natural range 0 to SCALE-1 := 0;
    signal col_r, col_c : natural range 0 to CHAR_PITCH-1 := 0;
    signal let_r, let_c : natural range 0 to LEN-1 := 0;
    signal vsub_r, vsub_c : natural range 0 to SCALE-1 := 0;
    signal row_r, row_c : natural range 0 to CHAR_HEIGHT-1 := 0;
    signal inside : std_logic;
begin
    inside <= '1' when (hcount >= X) and (hcount < X + W) and (vcount >= Y) and (vcount < Y + H) else '0';

    -- This pixel's place, one step on from the last pixel's place
    process (hcount, vcount, sub_r, col_r, let_r, vsub_r, row_r)
    begin
        sub_c <= sub_r;
        col_c <= col_r;
        let_c <= let_r;
        vsub_c <= vsub_r;
        row_c <= row_r;

        if hcount = X then --left edge: start the line over
            sub_c <= 0;
            col_c <= 0;
            let_c <= 0;
            -- rows only step here, so once per line
            if vcount = Y then
                vsub_c <= 0;
                row_c <= 0;
            elsif vsub_r = SCALE-1 then
                vsub_c <= 0;
                if row_r < CHAR_HEIGHT-1 then
                    row_c <= row_r + 1;
                end if;
            else
                vsub_c <= vsub_r + 1;
            end if;
        elsif sub_r = SCALE-1 then --end of a font dot
            sub_c <= 0;
            if col_r = CHAR_PITCH-1 then --end of the gap, next letter
                col_c <= 0;
                if let_r < LEN-1 then
                    let_c <= let_r + 1;
                end if;
            else
                col_c <= col_r + 1;
            end if;
        else
            sub_c <= sub_r + 1;
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            sub_r <= sub_c;
            col_r <= col_c;
            let_r <= let_c;
            vsub_r <= vsub_c;
            row_r <= row_c;

            -- Font bit 4 is the leftmost dot, column 5 is the gap
            if (inside = '1') and (col_c < CHAR_WIDTH) then
                lit <= msg(let_c)(row_c)(CHAR_WIDTH-1 - col_c);
            else
                lit <= '0';
            end if;
        end if;
    end process;
end architecture;
