-- paddle
-- One paddle. Moves a constant min(8, max_speed) px per frame while up or down is held,
-- stops at the edges (decision 014).
-- vel = how far it actually moved this frame (0 when frozen or at an edge).
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.pong_pkg.all;

entity paddle is
    port (
        clk : in std_logic;
        start : in std_logic; --frame_tick, one update per frame
        freeze : in std_logic; --1 = don't move
        recenter : in std_logic; --pulse, kept until the next update
        up, down : in std_logic; --both 1 = stop
        max_speed : in unsigned(3 downto 0); --8 for players, lower for the computer
        y : out unsigned(8 downto 0); --top of the paddle
        vel : out signed(4 downto 0); --+ is down
        done : out std_logic --pulse, y and vel are new
    );
end entity;

architecture arch of paddle is
    signal y_r : unsigned(8 downto 0) := to_unsigned(PADDLE_START_Y, 9);
    signal vel_r : signed(4 downto 0) := (others => '0');
    signal recenter_pend : std_logic := '0'; --recenter seen, waiting for the update
    signal step : unsigned(3 downto 0);
begin
    y <= y_r;
    vel <= vel_r;

    -- min(8, max_speed)
    step <= to_unsigned(PADDLE_SPEED, 4) when max_speed > PADDLE_SPEED else max_speed;

    process (clk)
    begin
        if rising_edge(clk) then
            done <= start; --update takes one clock, same for both paddles

            if start = '1' then
                if (recenter_pend = '1') or (recenter = '1') then --wins over freeze
                    y_r <= to_unsigned(PADDLE_START_Y, 9);
                    vel_r <= (others => '0');
                    recenter_pend <= '0';
                elsif (freeze = '1') or (up = down) then --frozen, nothing held, or both held
                    vel_r <= (others => '0');
                elsif up = '1' then
                    if y_r >= step then
                        y_r <= y_r - step;
                        vel_r <= -signed(resize(step, 5));
                    else --top edge, move only what's left
                        y_r <= (others => '0');
                        vel_r <= -signed(resize(y_r, 5));
                    end if;
                else --down
                    if resize(y_r, 10) + step <= PADDLE_Y_MAX then --10 bits so the add can't wrap
                        y_r <= y_r + step;
                        vel_r <= signed(resize(step, 5));
                    else --bottom edge
                        y_r <= to_unsigned(PADDLE_Y_MAX, 9);
                        vel_r <= signed(resize(PADDLE_Y_MAX - y_r, 5));
                    end if;
                end if;
            elsif recenter = '1' then
                recenter_pend <= '1';
            end if;
        end if;
    end process;
end architecture;
