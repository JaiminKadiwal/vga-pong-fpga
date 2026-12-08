-- pong_top
-- Wiring only: clock, buttons, the game blocks and the renderer.
-- One update per frame runs down a chain: frame_tick -> paddles -> ball -> game_fsm.
-- Right paddle: P2 buttons, or cpu_player in VS COMPUTER (slower, CPU_PADDLE_SPEED).
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.game_types_pkg.all;
use work.game_config_pkg.all;

entity pong_top is
    port (
        clk_12 : in std_logic; --12 MHz board clock
        btn : in std_logic_vector(BUTTON_BITS-1 downto 0); --active low: 0 P1 up, 1 P1 down, 2 P2 up, 3 P2 down
        red, green, blue : out std_logic_vector(1 downto 0); --VGA Pmod
        hsync, vsync : out std_logic
    );
end entity;

architecture arch of pong_top is
    signal clk, locked : std_logic;

    -- Beam
    signal hcount, vcount : unsigned(9 downto 0);
    signal hsync_t, vsync_t, blank, frame_tick : std_logic;

    signal held : std_logic_vector(BUTTON_BITS-1 downto 0);

    -- game_fsm controls
    signal freeze_paddles, freeze_ball, recenter, serve, serve_dir, serve_up, right_is_wall : std_logic;
    signal mode : game_mode_t;
    signal ui : ui_state_t;

    -- Paddles and ball
    signal paddle_l_y, paddle_r_y : unsigned(PADDLE_Y_BITS-1 downto 0);
    signal paddle_l_vel, paddle_r_vel : signed(PADDLE_VEL_BITS-1 downto 0);
    signal paddle_done, paddle_r_done : std_logic;
    signal ball_x : signed(BALL_X_BITS-1 downto 0);
    signal ball_y : unsigned(BALL_Y_BITS-1 downto 0);
    signal events : ball_events_t;
    signal ball_done, ball_right : std_logic;

    -- Computer opponent
    signal cpu_on, cpu_up, cpu_down, r_up, r_down : std_logic;
    signal r_speed : unsigned(PADDLE_MAX_SPEED_BITS-1 downto 0);

    constant PLAYER_SPEED : unsigned(PADDLE_MAX_SPEED_BITS-1 downto 0) :=
        to_unsigned(PADDLE_SPEED, PADDLE_MAX_SPEED_BITS);
    constant CPU_SPEED : unsigned(PADDLE_MAX_SPEED_BITS-1 downto 0) :=
        to_unsigned(CPU_PADDLE_SPEED, PADDLE_MAX_SPEED_BITS);
begin
    u_clock : entity work.clocking
        port map (clk_12 => clk_12, clk => clk, locked => locked);

    u_timing : entity work.vga_timing
        port map (clk => clk, hcount => hcount, vcount => vcount, hsync => hsync_t, vsync => vsync_t,
                  blank => blank, frame_tick => frame_tick);

    u_buttons : entity work.buttons
        port map (clk => clk, btn_i => btn, held_o => held);

    -- Both paddles update on frame_tick and finish on the same clock
    u_paddle_l : entity work.paddle
        port map (clk => clk, start => frame_tick, freeze => freeze_paddles, recenter => recenter,
                  up => held(P1_UP_BIT), down => held(P1_DOWN_BIT), max_speed => PLAYER_SPEED,
                  y => paddle_l_y, vel => paddle_l_vel, done => paddle_done);

    u_paddle_r : entity work.paddle
        port map (clk => clk, start => frame_tick, freeze => freeze_paddles, recenter => recenter,
                  up => r_up, down => r_down, max_speed => r_speed,
                  y => paddle_r_y, vel => paddle_r_vel, done => paddle_r_done);

    -- Ball moves after the paddles, against this frame's paddles
    u_ball : entity work.ball
        port map (clk => clk, start => paddle_done, freeze => freeze_ball, serve => serve,
                  serve_dir => serve_dir, serve_up => serve_up, right_is_wall => right_is_wall,
                  paddle_l_y => paddle_l_y, paddle_r_y => paddle_r_y,
                  paddle_l_vel => paddle_l_vel, paddle_r_vel => paddle_r_vel,
                  x => ball_x, y => ball_y, going_right => ball_right, events => events, done => ball_done);

    -- Computer: decides on frame_tick, the paddle uses it on the next frame
    cpu_on <= '1' when mode = VS_COMPUTER else '0';

    u_cpu : entity work.cpu_player
        port map (clk => clk, start => frame_tick, enable => cpu_on, ball_y => ball_y, going_right => ball_right,
                  paddle_y => paddle_r_y, up => cpu_up, down => cpu_down);

    r_up <= cpu_up when cpu_on = '1' else held(P2_UP_BIT);
    r_down <= cpu_down when cpu_on = '1' else held(P2_DOWN_BIT);
    r_speed <= CPU_SPEED when cpu_on = '1' else PLAYER_SPEED;

    -- FSM reads the ball's events last
    u_fsm : entity work.game_fsm
        port map (clk => clk, locked => locked, start => ball_done, events => events, held => held,
                  freeze_paddles => freeze_paddles, freeze_ball => freeze_ball, recenter => recenter,
                  serve => serve, serve_dir => serve_dir, serve_up => serve_up,
                  right_is_wall => right_is_wall, mode => mode, ui => ui);

    u_render : entity work.renderer
        port map (clk => clk, hcount => hcount, vcount => vcount, hsync => hsync_t, vsync => vsync_t,
                  blank => blank, ui => ui, paddle_l_y => paddle_l_y, paddle_r_y => paddle_r_y,
                  ball_x => ball_x, ball_y => ball_y, red => red, green => green, blue => blue,
                  hsync_o => hsync, vsync_o => vsync);
end architecture;
