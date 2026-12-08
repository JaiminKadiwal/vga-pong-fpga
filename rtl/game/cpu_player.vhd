-- cpu_player
-- Presses the right paddle's up and down buttons in VS COMPUTER.
-- Ball coming toward it: chase the ball's height. Ball going away: drift back to the middle.
-- Looks at the ball only every CPU_REACTION_FRAMES frames, and stops inside CPU_DEAD_ZONE,
-- so it can be beaten (its paddle is also slower, set in pong_top).
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.game_config_pkg.all;

entity cpu_player is
    port (
        clk : in std_logic;
        start : in std_logic; --frame_tick, one decision per frame
        enable : in std_logic; --1 = VS COMPUTER
        ball_y : in unsigned(BALL_Y_BITS - 1 downto 0); --top of the ball
        going_right : in std_logic; --1 = ball heading toward this paddle
        paddle_y : in unsigned(PADDLE_Y_BITS - 1 downto 0); --top of its own paddle
        up, down : out std_logic := '0' --fake button presses
    );
end entity;

architecture arch of cpu_player is
    constant REST_MID : integer := (FIELD_TOP + FIELD_BOTTOM) / 2; --246, paddle center when waiting

    signal look_cnt : natural range 0 to CPU_REACTION_FRAMES - 1 := 0; --0 = look at the ball this frame
    signal target : unsigned(PADDLE_Y_BITS downto 0) := to_unsigned(REST_MID, PADDLE_Y_BITS + 1); --where its center should go
    signal pad_mid : unsigned(PADDLE_Y_BITS downto 0); --its paddle's center now
begin
    pad_mid <= resize(paddle_y, PADDLE_Y_BITS + 1) + PADDLE_HEIGHT / 2;

    process (clk)
    begin
        if rising_edge(clk) then
            if start = '1' then
                if enable = '0' then
                    up <= '0';
                    down <= '0';
                    look_cnt <= 0;
                    target <= to_unsigned(REST_MID, PADDLE_Y_BITS + 1);
                else
                    -- Look: only every CPU_REACTION_FRAMES frames, so it reacts late
                    if look_cnt = 0 then
                        if going_right = '1' then
                            target <= resize(ball_y, PADDLE_Y_BITS + 1) + BALL_HEIGHT / 2; --ball center
                        else
                            target <= to_unsigned(REST_MID, PADDLE_Y_BITS + 1);
                        end if;
                    end if;
                    if look_cnt = CPU_REACTION_FRAMES - 1 then
                        look_cnt <= 0;
                    else
                        look_cnt <= look_cnt + 1;
                    end if;

                    -- Move: every frame, toward the last target, stop when close enough
                    if pad_mid + CPU_DEAD_ZONE < target then
                        up <= '0';
                        down <= '1';
                    elsif pad_mid > target + CPU_DEAD_ZONE then
                        up <= '1';
                        down <= '0';
                    else
                        up <= '0';
                        down <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
end architecture;
