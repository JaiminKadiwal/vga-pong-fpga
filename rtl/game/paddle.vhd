-- paddle
-- One paddle. Moves a constant min(8, max_speed) px per frame while up or down is held,
-- stops at the edges (decision 014).
-- vel = how far it actually moved this frame (0 when frozen or at an edge).
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.game_config_pkg.all;

entity paddle is
    port (
        clk : in std_logic;
        start : in std_logic; --frame_tick from vga_timing
        freeze : in std_logic; --1 = don't move from FSM
        recenter : in std_logic; --pulse, kept until the next update, from FSM
        up, down : in std_logic; --both 1 = stop 
        max_speed : in unsigned(PADDLE_MAX_SPEED_BITS - 1 downto 0); --8 for players, lower for the computer
        y : out unsigned(PADDLE_Y_BITS - 1 downto 0); --top of the paddle
        vel : out signed(PADDLE_VEL_BITS - 1 downto 0); --how many pixels did the paddle move? Up -ve, down +ve
        done : out std_logic --pulse, paddle is done, send done to ball and ball starts
    );
end entity;

architecture arch of paddle is
    signal y_r : unsigned(PADDLE_Y_BITS - 1 downto 0) := to_unsigned(INIT_PADDLE_Y, PADDLE_Y_BITS); --Output register
    signal vel_r : signed(PADDLE_VEL_BITS - 1 downto 0) := (others => '0'); --position moved register
    signal recenter_pend : std_logic := '0'; -- Recenter came in but not attented so pending 
    signal step : unsigned(PADDLE_MAX_SPEED_BITS - 1 downto 0);
begin
    y <= y_r;
    vel <= vel_r;

    -- min(8, max_speed)
    step <= to_unsigned(PADDLE_SPEED, PADDLE_MAX_SPEED_BITS) when max_speed > PADDLE_SPEED else max_speed;

    process (clk)
    begin
        if rising_edge(clk) then
            done <= start; --update takes one clock, same for both paddles

            if start = '1' then
                if (recenter_pend = '1') or (recenter = '1') then --wins over freeze
                    y_r <= to_unsigned(INIT_PADDLE_Y, PADDLE_Y_BITS);
                    vel_r <= (others => '0');
                    recenter_pend <= '0';
                elsif (freeze = '1') or (up = down) then --frozen, nothing held, or both held
                    vel_r <= (others => '0');
                elsif up = '1' then
                    if y_r >= resize(step, PADDLE_Y_BITS) + PADDLE_MIN_Y then
                        y_r <= y_r - step;
                        vel_r <= - signed(resize(step, PADDLE_VEL_BITS));
                    else --top edge, move only what's left
                        y_r <= to_unsigned(PADDLE_MIN_Y, PADDLE_Y_BITS);
                        vel_r <= - signed(resize(y_r - PADDLE_MIN_Y, PADDLE_VEL_BITS));
                    end if;
                else --down
                    if resize(y_r, PADDLE_Y_BITS + 1) + step <= PADDLE_MAX_Y then --1 bit wider so the add can't wrap
                        y_r <= y_r + step;
                        vel_r <= signed(resize(step, PADDLE_VEL_BITS));
                    else --bottom edge
                        y_r <= to_unsigned(PADDLE_MAX_Y, PADDLE_Y_BITS);
                        vel_r <= signed(resize(PADDLE_MAX_Y - y_r, PADDLE_VEL_BITS));
                    end if;
                end if;
            elsif recenter = '1' then
                recenter_pend <= '1';
            end if;
        end if;
    end process;
end architecture;