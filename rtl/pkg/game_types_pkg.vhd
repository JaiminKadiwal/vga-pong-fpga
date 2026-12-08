library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

package game_types_pkg is

    -- Screen types
    type screen_t is (
        WELCOME,
        MENU,
        GAME,
        WINNER
    );

    -- Game modes
    type game_mode_t is (
        PRACTICE,
        TWO_PLAYER,
        VS_COMPUTER
    );

    -- Score width, 0 to 99
    constant SCORE_BITS : integer := 7;

    -- What the ball did this frame. game_fsm decides what it means.
    type ball_events_t is record
        paddle_hit : std_logic; --bounced off a paddle
        wall_hit : std_logic; --top, bottom or practice wall
        out_left : std_logic; --fully past the left edge
        out_right : std_logic; --fully past the right edge
    end record;

    -- Everything the renderer needs from game_fsm
    type ui_state_t is record
        screen : screen_t;
        menu_sel : game_mode_t; --highlighted mode in the menu
        mode : game_mode_t;
        score_l : unsigned(SCORE_BITS-1 downto 0); --practice: current streak
        score_r : unsigned(SCORE_BITS-1 downto 0); --practice: best streak
        winner : std_logic; --0 left, 1 right
    end record;

end package game_types_pkg;
