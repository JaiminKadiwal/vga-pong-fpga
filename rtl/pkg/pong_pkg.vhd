-- pong_pkg
-- Shared constants and types. One source of truth for both of us: agree before changing.
-- Holds screen and object sizes, speeds, bus widths, and the records from docs/interfaces.md.
-- Sizes and speeds are set by the golden model (spec section 4).
-- PROVISIONAL (Jaimin, Dec 6): only what game_fsm, paddle and ball need so far. Names can change when Farren
-- fills in the rest from rtl/pkg/README.md.

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

package pong_pkg is
    type mode_t is (TWO_PLAYER, PRACTICE, VS_CPU);
    type screen_t is (MENU, GAME, WINNER);

    type ball_events_t is record
        paddle_hit : std_logic; --bounced off a paddle
        wall_hit : std_logic; --top, bottom or practice wall, FSM doesn't use it
        out_left : std_logic; --fully past the left edge
        out_right : std_logic; --fully past the right edge
    end record;

    type ui_state_t is record
        screen : screen_t;
        menu_sel : mode_t; --highlighted label in the menu
        mode : mode_t;
        score_l, score_r : unsigned(6 downto 0); --practice: streak and best
        winner : std_logic; --0 left, 1 right
    end record;

    -- Game numbers, in frames or points
    constant HOLD_FRAMES : natural := 60; --button hold for menu and exit, about 1 s
    constant SERVE_FRAMES : natural := 90; --ball waits in the center, 1.5 s (decision 016)
    constant WIN_POINTS : natural := 7;
    constant SCORE_MAX : natural := 99; --display stops here

    -- Paddles, in pixels (ball.md Sizes, decision 014)
    constant PADDLE_H : natural := 112;
    constant PADDLE_W : natural := 12;
    constant PADDLE_START_Y : natural := 184; --(480 - 112) / 2
    constant PADDLE_Y_MAX : natural := 368; --480 - 112, lowest top position
    constant PADDLE_SPEED : natural := 8; --px per frame while held

    -- Ball, whole pixels unless it says raw (raw = 1/16 px, 4 fraction bits, ball.md)
    constant FRAC_BITS : natural := 4;
    constant BALL_SIZE : natural := 8;
    constant SERVE_X : natural := 316; --(640 - 8) / 2
    constant SERVE_Y : natural := 236; --(480 - 8) / 2
    constant SERVE_DY : natural := 7; --raw, about 6 degrees (decision 016)
    constant BALL_Y_MIN : natural := 1; --just under the top wall line
    constant BALL_Y_MAX : natural := 471; --bottom of the ball at 478, just over the bottom wall
    constant HIT_X_L : natural := 28; --left paddle face
    constant HIT_X_R : natural := 604; --ball x when touching the right paddle face
    constant WALL_X : natural := 631; --ball x when touching the practice wall
    constant OUT_X_L : integer := -8; --fully past the left edge
    constant OUT_X_R : natural := 639; --past this is fully out on the right
    constant HITS_PER_LEVEL : natural := 5;
    constant LEVEL_MAX : natural := 6;

    -- Speed and angle tables, raw. Columns: 6.4, 19.3, 32.1, 45 degrees (ball.md Speed steps)
    type level_table_t is array (0 to LEVEL_MAX) of natural;
    type angle_row_t is array (0 to 3) of natural;
    type angle_table_t is array (0 to LEVEL_MAX) of angle_row_t;
    type zone_start_t is array (0 to 7) of natural;

    constant BALL_DX : level_table_t := (64, 96, 120, 136, 148, 156, 160);
    constant ZONE_DY : angle_table_t := (
        (7, 22, 40, 64),
        (11, 34, 60, 96),
        (14, 42, 75, 120),
        (15, 48, 85, 136),
        (17, 52, 93, 148),
        (18, 55, 98, 156),
        (18, 56, 101, 160)
    );
    constant ZONE_START : zone_start_t := (0, 15, 30, 45, 59, 74, 89, 104); --hit offset where each zone starts
end package;
