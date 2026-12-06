-- ball
-- Fixed-point position and velocity, bounces, hit angle, speed steps.
-- Reports events only, the FSM decides what they mean.
-- Design: docs/ball.md (collision rules, number formats, tables)
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.pong_pkg.all;

entity ball is
    port (
        clk : in std_logic;
        start : in std_logic; --paddle_done, one update per frame
        freeze : in std_logic; --1 = stay still
        serve : in std_logic; --pulse, kept until the next update, wins over freeze
        serve_dir : in std_logic; --0 toward left, 1 toward right
        serve_up : in std_logic; --1 serve goes up, 0 down
        right_is_wall : in std_logic; --practice: wall at x = 639 instead of a paddle
        paddle_l_y, paddle_r_y : in unsigned(8 downto 0); --this frame's paddles
        paddle_l_vel, paddle_r_vel : in signed(4 downto 0);
        x : out signed(10 downto 0); --whole pixels only
        y : out unsigned(8 downto 0);
        events : out ball_events_t; --valid on the clock done is high
        done : out std_logic
    );
end entity;

architecture arch of ball is
    constant ONE_PX : natural := 2 ** FRAC_BITS; --raw units in one pixel

    -- Position and velocity, 4 fraction bits (raw = 1/16 px)
    signal px : signed(14 downto 0) := to_signed(SERVE_X * ONE_PX, 15); --11.4
    signal py : unsigned(12 downto 0) := to_unsigned(SERVE_Y * ONE_PX, 13); --9.4
    signal dx : signed(8 downto 0) := (others => '0'); --5.4
    signal dy : signed(9 downto 0) := (others => '0'); --6.4, wider for the hit sum
    signal level : natural range 0 to LEVEL_MAX := 0;
    signal hit_cnt : natural range 0 to HITS_PER_LEVEL - 1 := 0; --hits since the last level up
    signal is_out : std_logic := '1'; --stopped, waiting for serve (also at power-up)
    signal serve_pend : std_logic := '0';

    -- The update takes two clocks: A moves and bounces off top and bottom, B checks paddles and out
    signal step_b : std_logic := '0';
    signal moving : std_logic := '0'; --0 = frozen, serving or out: no move, no events
    signal x_old, x_mv : signed(14 downto 0) := (others => '0');
    signal y_mv : unsigned(12 downto 0) := (others => '0');
    signal dy_mv : signed(9 downto 0) := (others => '0');
    signal wall_tb : std_logic := '0'; --bounced off top or bottom in A

    -- Step A math
    signal x_sum : signed(14 downto 0);
    signal y_sum : signed(13 downto 0); --signed and 1 bit wider, can go below 0 near the top

    -- Step B math, whole pixels
    signal xo, xn : signed(10 downto 0);
    signal yb : unsigned(8 downto 0);
    signal over_l, over_r, hit_l, hit_r, hit_w : std_logic;
    signal pad_y : unsigned(8 downto 0);
    signal pad_vel : signed(4 downto 0);
    signal offset : unsigned(9 downto 0); --0 = ball just touching the paddle's top, 118 = bottom
    signal zone : natural range 0 to 7;
    signal level_nx : natural range 0 to LEVEL_MAX;
    signal hits_nx : natural range 0 to HITS_PER_LEVEL - 1;
    signal dx_mag, bend, nudge, dy_sum, dy_hit : signed(10 downto 0); --raw, 11 bits so nothing wraps

    -- Zone 0 to 7 from the hit offset, compares only
    function zone_of(off : unsigned) return natural is
        variable z : natural range 0 to 7 := 0;
    begin
        for i in 1 to 7 loop
            if off >= ZONE_START(i) then
                z := i;
            end if;
        end loop;
        return z;
    end function;

    -- Table column for a zone: 3 and 4 are the flattest, 0 and 7 the steepest
    function angle_col(z : natural) return natural is
    begin
        if z <= 3 then
            return 3 - z;
        else
            return z - 4;
        end if;
    end function;

begin
    x <= px(14 downto 4);
    y <= py(12 downto 4);

    x_sum <= px + resize(dx, 15);
    y_sum <= signed(resize(py, 14)) + resize(dy, 14);

    xo <= x_old(14 downto 4);
    xn <= x_mv(14 downto 4);
    yb <= y_mv(12 downto 4);

    -- Ball overlaps the paddle vertically, 10 bits so the adds can't wrap
    over_l <= '1' when (resize(yb, 10) + (BALL_SIZE - 1) >= paddle_l_y) and
                       (yb <= resize(paddle_l_y, 10) + (PADDLE_H - 1)) else '0';
    over_r <= '1' when (resize(yb, 10) + (BALL_SIZE - 1) >= paddle_r_y) and
                       (yb <= resize(paddle_r_y, 10) + (PADDLE_H - 1)) else '0';

    -- Only a hit if the ball reaches the face during this move (old x in front, new x past it)
    hit_l <= '1' when (dx < 0) and (xo >= HIT_X_L) and (xn < HIT_X_L) and (over_l = '1') else '0';
    hit_r <= '1' when (right_is_wall = '0') and (dx > 0) and (xo <= HIT_X_R) and (xn > HIT_X_R)
                      and (over_r = '1') else '0';
    hit_w <= '1' when (right_is_wall = '1') and (dx > 0) and (xn > WALL_X) else '0';

    -- New angle on a paddle hit
    pad_y <= paddle_l_y when hit_l = '1' else paddle_r_y;
    pad_vel <= paddle_l_vel when hit_l = '1' else paddle_r_vel;
    offset <= resize(yb, 10) + (BALL_SIZE - 1) - resize(pad_y, 10);
    zone <= zone_of(offset);

    level_nx <= level + 1 when (hit_cnt = HITS_PER_LEVEL - 1) and (level < LEVEL_MAX) else level;
    hits_nx <= 0 when hit_cnt = HITS_PER_LEVEL - 1 else hit_cnt + 1;

    dx_mag <= to_signed(BALL_DX(level_nx), 11);
    bend <= -to_signed(ZONE_DY(level_nx)(angle_col(zone)) / 2, 11) when zone <= 3 --top half bends up
            else to_signed(ZONE_DY(level_nx)(angle_col(zone)) / 2, 11);
    nudge <= shift_left(resize(pad_vel, 11), 1); --vel / 8 px is vel x 2 in raw units
    dy_sum <= resize(dy_mv, 11) + bend + nudge;
    dy_hit <= dx_mag when dy_sum > dx_mag else --clamp to 45 degrees
              -dx_mag when dy_sum < -dx_mag else
              dy_sum;

    process (clk)
    begin
        if rising_edge(clk) then
            done <= '0';
            step_b <= '0';

            if serve = '1' then
                serve_pend <= '1';
            end if;

            -- Step A
            if start = '1' then
                step_b <= '1';
                if (serve_pend = '1') or (serve = '1') then --recenter at start speed
                    px <= to_signed(SERVE_X * ONE_PX, 15);
                    py <= to_unsigned(SERVE_Y * ONE_PX, 13);
                    if serve_dir = '1' then
                        dx <= to_signed(BALL_DX(0), 9);
                    else
                        dx <= to_signed(-BALL_DX(0), 9);
                    end if;
                    if serve_up = '1' then
                        dy <= to_signed(-SERVE_DY, 10);
                    else
                        dy <= to_signed(SERVE_DY, 10);
                    end if;
                    level <= 0;
                    hit_cnt <= 0;
                    is_out <= '0';
                    serve_pend <= '0';
                    moving <= '0';
                elsif (freeze = '1') or (is_out = '1') then
                    moving <= '0';
                else
                    moving <= '1';
                    x_old <= px;
                    x_mv <= x_sum;
                    if y_sum < BALL_Y_MIN * ONE_PX then --top wall: snap and flip
                        y_mv <= to_unsigned(BALL_Y_MIN * ONE_PX, 13);
                        dy_mv <= -dy;
                        wall_tb <= '1';
                    elsif y_sum >= (BALL_Y_MAX + 1) * ONE_PX then --bottom wall: whole pixel past 471
                        y_mv <= to_unsigned(BALL_Y_MAX * ONE_PX, 13);
                        dy_mv <= -dy;
                        wall_tb <= '1';
                    else
                        y_mv <= unsigned(y_sum(12 downto 0));
                        dy_mv <= dy;
                        wall_tb <= '0';
                    end if;
                end if;
            end if;

            -- Step B
            if step_b = '1' then
                done <= '1';
                events.paddle_hit <= '0'; --fresh events every update
                events.wall_hit <= '0';
                events.out_left <= '0';
                events.out_right <= '0';

                if moving = '1' then
                    py <= y_mv;
                    dy <= dy_mv;
                    events.wall_hit <= wall_tb;

                    if (hit_l = '1') or (hit_r = '1') then
                        level <= level_nx;
                        hit_cnt <= hits_nx;
                        dy <= resize(dy_hit, 10);
                        events.paddle_hit <= '1';
                        if hit_l = '1' then --snap to the face, now heading right
                            px <= to_signed(HIT_X_L * ONE_PX, 15);
                            dx <= resize(dx_mag, 9);
                        else
                            px <= to_signed(HIT_X_R * ONE_PX, 15);
                            dx <= -resize(dx_mag, 9);
                        end if;
                    elsif hit_w = '1' then --practice wall: flip dx, keep dy, no speed step
                        px <= to_signed(WALL_X * ONE_PX, 15);
                        dx <= -dx;
                        events.wall_hit <= '1';
                    else
                        px <= x_mv;
                        if xn <= OUT_X_L then
                            events.out_left <= '1';
                            is_out <= '1';
                        elsif xn > OUT_X_R then
                            events.out_right <= '1';
                            is_out <= '1';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
end architecture;
