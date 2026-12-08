-- ball
-- Fixed-point position and velocity, bounces, hit angle, speed steps.
-- Reports events only, the FSM decides what they mean.
-- Design: docs/ball.md (collision rules, number formats, tables)
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.game_types_pkg.all;
use work.game_config_pkg.all;

entity ball is
    port (
        clk : in std_logic;
        start : in std_logic; --paddle_done, one update per frame
        freeze : in std_logic; --1 = stay still
        serve : in std_logic; --pulse, kept until the next update, wins over freeze
        serve_dir : in std_logic; --0 toward left, 1 toward right
        serve_up : in std_logic; --1 serve goes up, 0 down
        right_is_wall : in std_logic; --practice: wall at x = 638 to 639 instead of a paddle
        paddle_l_y, paddle_r_y : in unsigned(PADDLE_Y_BITS - 1 downto 0); --this frame's paddles
        paddle_l_vel, paddle_r_vel : in signed(PADDLE_VEL_BITS - 1 downto 0);
        x : out signed(BALL_X_BITS - 1 downto 0); --whole pixels only
        y : out unsigned(BALL_Y_BITS - 1 downto 0);
        going_right : out std_logic; --1 = dx > 0, for cpu_player
        events : out ball_events_t; --valid on the clock done is high
        done : out std_logic
    );
end entity;

architecture arch of ball is
    -- Position and velocity, 4 fraction bits (raw = 1/16 px)
    signal px : signed(BALL_X_RAW_BITS - 1 downto 0) := to_signed(INIT_BALL_X_RAW, BALL_X_RAW_BITS); --11.4
    signal py : unsigned(BALL_Y_RAW_BITS - 1 downto 0) := to_unsigned(INIT_BALL_Y_RAW, BALL_Y_RAW_BITS); --9.4
    signal dx : signed(BALL_VX_BITS - 1 downto 0) := (others => '0'); --5.4
    signal dy : signed(BALL_VY_BITS - 1 downto 0) := (others => '0'); --6.4, wider for the hit sum
    signal level : natural range 0 to MAX_SPEED_LEVEL := INIT_SPEED_LEVEL;
    signal hit_cnt : natural range 0 to HITS_PER_LEVEL - 1 := INIT_HIT_COUNT; --hits since the last level up
    signal is_out : std_logic := '1'; --stopped, waiting for serve (also at power-up)
    signal serve_pend : std_logic := '0';

    -- The update takes two clocks: A moves and bounces off top and bottom, B checks paddles and out
    signal step_b : std_logic := '0';
    signal moving : std_logic := '0'; --0 = frozen, serving or out: no move, no events
    signal x_old, x_mv : signed(BALL_X_RAW_BITS - 1 downto 0) := (others => '0');
    signal y_mv : unsigned(BALL_Y_RAW_BITS - 1 downto 0) := (others => '0');
    signal dy_mv : signed(BALL_VY_BITS - 1 downto 0) := (others => '0');
    signal wall_tb : std_logic := '0'; --bounced off top or bottom in A

    -- Step A math
    signal x_sum : signed(BALL_X_RAW_BITS - 1 downto 0);
    signal y_sum : signed(BALL_Y_RAW_BITS downto 0); --signed and 1 bit wider, can go below 0 near the top

    -- Step B math, whole pixels
    signal xo, xn : signed(BALL_X_BITS - 1 downto 0);
    signal yb : unsigned(BALL_Y_BITS - 1 downto 0);
    signal over_l, over_r, hit_l, hit_r, hit_w : std_logic;
    signal pad_y : unsigned(PADDLE_Y_BITS - 1 downto 0);
    signal pad_vel : signed(PADDLE_VEL_BITS - 1 downto 0);
    signal offset : unsigned(PADDLE_Y_BITS downto 0); --0 = ball just touching the paddle's top, 118 = bottom
    signal zone : natural range 0 to PADDLE_REGIONS - 1;
    signal level_nx : natural range 0 to MAX_SPEED_LEVEL;
    signal hits_nx : natural range 0 to HITS_PER_LEVEL - 1;
    signal dx_mag, bend, nudge, dy_sum, dy_hit : signed(10 downto 0); --raw, 11 bits so nothing wraps

    -- Zone 0 to 7 from the hit offset, compares only
    function zone_of(off : unsigned) return natural is
        variable z : natural range 0 to PADDLE_REGIONS - 1 := 0;
    begin
        for i in 1 to PADDLE_REGIONS - 1 loop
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
    x <= px(BALL_X_RAW_BITS - 1 downto FRACTION_BITS); --Ignore fraction bits
    y <= py(BALL_Y_RAW_BITS - 1 downto FRACTION_BITS); --Ignore fraction bits
    going_right <= '1' when dx > 0 else '0'; --For CPU computer

    x_sum <= px + resize(dx, BALL_X_RAW_BITS); --Where ball lands
    y_sum <= signed(resize(py, BALL_Y_RAW_BITS + 1)) + resize(dy, BALL_Y_RAW_BITS + 1);

    xo <= x_old(BALL_X_RAW_BITS - 1 downto FRACTION_BITS); --x_old without fractions
    xn <= x_mv(BALL_X_RAW_BITS - 1 downto FRACTION_BITS); --x_new without fractions
    yb <= y_mv(BALL_Y_RAW_BITS - 1 downto FRACTION_BITS); --y_new without fractions

    -- Ball overlaps the paddle vertically, 1 bit wider so the adds can't wrap
    over_l <= '1' when (resize(yb, PADDLE_Y_BITS + 1) + (BALL_HEIGHT - 1) >= paddle_l_y) and --ball's bottom is at or below paddle's top
        (yb <= resize(paddle_l_y, PADDLE_Y_BITS + 1) + (PADDLE_HEIGHT - 1)) else '0'; --ball's top is at or above paddle's bottom
    over_r <= '1' when (resize(yb, PADDLE_Y_BITS + 1) + (BALL_HEIGHT - 1) >= paddle_r_y) and
        (yb <= resize(paddle_r_y, PADDLE_Y_BITS + 1) + (PADDLE_HEIGHT - 1)) else '0';

    -- Only a hit if the ball reaches the face during this move (old x in front, new x past it)
    hit_l <= '1' when (dx < 0) and (xo >= LEFT_PADDLE_FACE) and (xn < LEFT_PADDLE_FACE) and (over_l = '1') else '0';
    hit_r <= '1' when (right_is_wall = '0') and (dx > 0) and (xo <= RIGHT_PADDLE_FACE) and (xn > RIGHT_PADDLE_FACE)
        and (over_r = '1') else '0';
    hit_w <= '1' when (right_is_wall = '1') and (dx > 0) and (xn > PRACTICE_BALL_MAX_X) else '0';

    -- New angle on a paddle hit
    pad_y <= paddle_l_y when hit_l = '1' else paddle_r_y; --Location of paddle that got hit
    pad_vel <= paddle_l_vel when hit_l = '1' else paddle_r_vel; --how many pixels did it move?
    offset <= resize(yb, PADDLE_Y_BITS + 1) + (BALL_HEIGHT - 1) - resize(pad_y, 10); --offset = ball's bottom - paddle's top
    zone <= zone_of(offset); --Find zone from (0-7)

    level_nx <= level + 1 when (hit_cnt = HITS_PER_LEVEL - 1) and (level < MAX_SPEED_LEVEL) else level;
    hits_nx <= 0 when hit_cnt = HITS_PER_LEVEL - 1 else hit_cnt + 1;

    dx_mag <= to_signed(BALL_SPEED(level_nx), 11);
    bend <= - to_signed(BALL_DY(level_nx)(angle_col(zone)) / 2 ** ZONE_BEND_SHIFT, 11) when zone <= 3 --top half bends up
        else to_signed(BALL_DY(level_nx)(angle_col(zone)) / 2 ** ZONE_BEND_SHIFT, 11);
    nudge <= resize(pad_vel * PADDLE_NUDGE_FACTOR, 11); --vel / 8 px is vel x 2 in raw units
    dy_sum <= resize(dy_mv, 11) + bend + nudge;
    dy_hit <= dx_mag when dy_sum > dx_mag else --clamp to 45 degrees
        - dx_mag when dy_sum < (-dx_mag) else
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
                    px <= to_signed(INIT_BALL_X_RAW, BALL_X_RAW_BITS);
                    py <= to_unsigned(INIT_BALL_Y_RAW, BALL_Y_RAW_BITS);
                    if serve_dir = '1' then
                        dx <= to_signed(SERVE_VX_RAW, BALL_VX_BITS);
                    else
                        dx <= to_signed(-SERVE_VX_RAW, BALL_VX_BITS);
                    end if;
                    if serve_up = '1' then
                        dy <= to_signed(-SERVE_VY_RAW, BALL_VY_BITS);
                    else
                        dy <= to_signed(SERVE_VY_RAW, BALL_VY_BITS);
                    end if;
                    level <= INIT_SPEED_LEVEL;
                    hit_cnt <= INIT_HIT_COUNT;
                    is_out <= '0';
                    serve_pend <= '0';
                    moving <= '0';
                elsif (freeze = '1') or (is_out = '1') then
                    moving <= '0';
                else
                    moving <= '1';
                    x_old <= px;
                    x_mv <= x_sum;
                    if y_sum < BALL_MIN_Y_RAW then --top wall: snap and flip
                        y_mv <= to_unsigned(BALL_MIN_Y_RAW, BALL_Y_RAW_BITS);
                        dy_mv <= - dy;
                        wall_tb <= '1';
                    elsif y_sum >= (BALL_MAX_Y + 1) * POSITION_SCALE then --bottom wall: whole pixel past BALL_MAX_Y (452)
                        y_mv <= to_unsigned(BALL_MAX_Y_RAW, BALL_Y_RAW_BITS);
                        dy_mv <= - dy;
                        wall_tb <= '1';
                    else
                        y_mv <= unsigned(y_sum(BALL_Y_RAW_BITS - 1 downto 0));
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
                        dy <= resize(dy_hit, BALL_VY_BITS);
                        events.paddle_hit <= '1';
                        if hit_l = '1' then --snap to the face, now heading right
                            px <= to_signed(LEFT_PADDLE_FACE * POSITION_SCALE, BALL_X_RAW_BITS);
                            dx <= resize(dx_mag, BALL_VX_BITS);
                        else
                            px <= to_signed(RIGHT_PADDLE_FACE * POSITION_SCALE, BALL_X_RAW_BITS);
                            dx <= - resize(dx_mag, BALL_VX_BITS);
                        end if;
                    elsif hit_w = '1' then --practice wall: flip dx, keep dy, no speed step
                        px <= to_signed(PRACTICE_BALL_MAX_X * POSITION_SCALE, BALL_X_RAW_BITS);
                        dx <= - dx;
                        events.wall_hit <= '1';
                    else
                        px <= x_mv;
                        if xn <= BALL_OUT_LEFT then
                            events.out_left <= '1';
                            is_out <= '1';
                        elsif xn >= BALL_OUT_RIGHT then
                            events.out_right <= '1';
                            is_out <= '1';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
end architecture;