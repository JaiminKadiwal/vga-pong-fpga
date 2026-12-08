library IEEE;
use IEEE.std_logic_1164.all;

use work.game_config_pkg.all;
use work.vga_config_pkg.all;
use work.graphics_pkg.all;

------------------------------------------------------------
-- SCREEN CONFIGURATION
--
-- FONT GEOMETRY
-- Native character dimensions = 5 x 7
-- Character pitch = Character width + Character gap
--
-- SCALED TEXT GEOMETRY
-- Character width  = CHAR_WIDTH * Scale
-- Character height = CHAR_HEIGHT * Scale
-- Character gap    = CHAR_GAP * Scale
-- Coordinates refer to top-left origins; right/bottom edges are exclusive
-- All scaled dimensions and screen positions are in VGA pixels
--
-- Message width = (Message'length * CHAR_PITCH - CHAR_GAP) * Scale
-- Score width = (Number of digits * CHAR_PITCH - CHAR_GAP) * Scale
--
-- TEXT POSITIONING
-- Centered X = (Screen width - Text width) / 2
-- Centered Y = Region Y + (Region height - Text height) / 2
--
-- MENU GRID (2 x 2, same layout as the two controllers)
-- Left box X = (Screen width - 2 * Box width - Gap) / 2
-- Right box X = Left box X + Box width + Gap
-- Bottom box Y = Top box Y + Box height + Gap
-- Text X = Box X + (Box width - Text width) / 2
-- Text Y = Box Y + (Box height - Text height) / 2
--
-- SCOREBOARD WITH COLON
-- Total width = 2 * Score width + Colon width + 2 * Gap
-- Left score X = (Screen width - Total width) / 2
-- Colon X = Left score X + Score width + Gap
-- Right score X = Colon X + Colon width + Gap
--
-- SCOREBOARD WITH LABELS
-- Group width = Label width + Gap + Score width
-- Label X = Group center - (Group width + 1) / 2
-- The +1 rounds half the group width upward for odd widths
-- Score X = Label X + Label width + Gap
--
-- DASHED CENTER LINE
-- Dash pitch = Dash length + Dash gap
-- White dash when:
--     (Pixel Y - Net Y) mod Dash pitch < Dash length
--
------------------------------------------------------------

package screen_config_pkg is

    ------------------------------------------------------------
    -- Colors, 2 bits per channel (VGA Pmod)
    ------------------------------------------------------------

    -- Background: black
    constant BG_RED   : std_logic_vector(1 downto 0) := "00";
    constant BG_GREEN : std_logic_vector(1 downto 0) := "00";
    constant BG_BLUE  : std_logic_vector(1 downto 0) := "00";

    -- Everything drawn: white
    constant FG_RED   : std_logic_vector(1 downto 0) := "11";
    constant FG_GREEN : std_logic_vector(1 downto 0) := "11";
    constant FG_BLUE  : std_logic_vector(1 downto 0) := "11";

    -- Spacing in unscaled bitmap columns
    constant CHAR_GAP : integer := 1;

    -- Distance between consecutive characters in bitmap columns
    constant CHAR_PITCH : integer := CHAR_WIDTH + CHAR_GAP;

    ------------------------------------------------------------
    -- Welcome screen parameters
    ------------------------------------------------------------

    -- Size of each bitmap cell in VGA pixels for the PONG title
    constant WELCOME_TITLE_SCALE : integer := 16;

    -- Top edge of the PONG title
    constant WELCOME_TITLE_Y : integer := 144;

    -- Size of each bitmap cell in VGA pixels for the PRESS ANY BUTTON message
    constant WELCOME_MSG_SCALE : integer := 3;

    -- Top edge of the PRESS ANY BUTTON message
    constant WELCOME_MSG_Y : integer := 300;

    ------------------------------------------------------------
    -- Menu screen parameters
    ------------------------------------------------------------

    -- Size of each bitmap cell in VGA pixels for the MENU title
    constant MENU_TITLE_SCALE : integer := 8;

    -- Top edge of the MENU title
    constant MENU_TITLE_Y : integer := 40;

    -- Size of each selection box
    constant MENU_BOX_WIDTH : integer := 260;
    constant MENU_BOX_HEIGHT : integer := 64;

    -- Blank space between boxes, across and down
    constant MENU_BOX_GAP : integer := 24;

    -- Thickness of the box outline
    constant MENU_ROW_BORDER : integer := 2;

    -- Top edge of the top row of boxes
    constant MENU_ROW_1_Y : integer := 150;

    -- Size of each bitmap cell in VGA pixels for the box labels
    constant MENU_OPTION_SCALE : integer := 3;

    -- Size of each bitmap cell in VGA pixels for the HOLD ONE BUTTON message
    constant MENU_MSG_SCALE : integer := 2;

    -- Top edge of the HOLD ONE BUTTON message
    constant MENU_MSG_Y : integer := 360;


    ------------------------------------------------------------
    -- Gameplay parameters
    ------------------------------------------------------------

    -- Number of digits per competitive score
    constant COMP_SCORE_DIGITS : integer := 1;

    -- Size of each bitmap cell in VGA pixels for the two-player score
    constant TWO_SCORE_SCALE : integer := 3;

    -- Blank horizontal space on each side of the colon
    constant TWO_SCORE_GAP : integer := 8;

    -- Two digits to represent 00 through 99
    constant PRACTICE_SCORE_DIGITS : integer := 2;

    -- Size of each bitmap cell in VGA pixels for the practice score
    constant PRACTICE_SCORE_SCALE : integer := 3;

    -- Horizontal center of the CURRENT group
    constant PRACTICE_LEFT_CENTER : integer := 160;

    -- Horizontal center of the BEST group
    constant PRACTICE_RIGHT_CENTER : integer := 480;

    -- Blank horizontal space between label and score
    constant PRACTICE_LABEL_GAP : integer := 12;

    -- Size of each bitmap cell in VGA pixels for the player/CPU score
    constant CPU_SCORE_SCALE : integer := 3;

    -- Horizontal center of the PLAYER group
    constant CPU_LEFT_CENTER : integer := 160;

    -- Horizontal center of the CPU group
    constant CPU_RIGHT_CENTER : integer := 480;

    -- Blank horizontal space between label and score
    constant CPU_LABEL_GAP : integer := 20;

    ------------------------------------------------------------
    -- Gameplay center line
    ------------------------------------------------------------

    -- Thickness of the line
    constant GAME_NET_WIDTH : integer := 2;

    -- Length of each dash
    constant GAME_DASH_LENGTH : integer := 8;

    -- Blank vertical distance between dashes
    constant GAME_DASH_GAP : integer := 8;

    ------------------------------------------------------------
    -- Winner screen parameters
    ------------------------------------------------------------

    -- Size of each bitmap cell in VGA pixels for the GAME OVER title
    constant WIN_TITLE_SCALE : integer := 8;

    -- Top edge of the GAME OVER title
    constant WIN_TITLE_Y : integer := 40;

    -- Size of each bitmap cell in VGA pixels for the winner message
    constant WIN_TEXT_SCALE : integer := 6;

    -- Top edge of the winner message
    constant WIN_TEXT_Y : integer := 150;

    -- Size of each bitmap cell in VGA pixels for the FINAL SCORE label
    constant WIN_LABEL_SCALE : integer := 3;

    -- Top edge of the FINAL SCORE label
    constant WIN_LABEL_Y : integer := 238;

    -- Size of each bitmap cell in VGA pixels for the final score
    constant WIN_SCORE_SCALE : integer := 8;

    -- Top edge of the final score
    constant WIN_SCORE_Y : integer := 280;

    -- Blank horizontal space on each side of the final score colon
    constant WIN_SCORE_GAP : integer := 16;

    -- Size of each bitmap cell in VGA pixels for the HOLD ALL 4 FOR MENU message
    constant WIN_MSG_SCALE : integer := 2;

    -- Top edge of the HOLD ALL 4 FOR MENU message
    constant WIN_MSG_Y : integer := 420;

    ------------------------------------------------------------
    -- Welcome screen geometry
    ------------------------------------------------------------

    -- PONG title
    constant WELCOME_TITLE_WIDTH : integer :=
        (MSG_PONG'length * CHAR_PITCH - CHAR_GAP)
        * WELCOME_TITLE_SCALE;
    constant WELCOME_TITLE_HEIGHT : integer := CHAR_HEIGHT * WELCOME_TITLE_SCALE;
    constant WELCOME_TITLE_X : integer := (H_ACTIVE - WELCOME_TITLE_WIDTH) / 2;

    -- PRESS ANY BUTTON message
    constant WELCOME_MSG_WIDTH : integer :=
        (MSG_PRESS_BUTTON'length * CHAR_PITCH - CHAR_GAP)
        * WELCOME_MSG_SCALE;
    constant WELCOME_MSG_HEIGHT : integer := CHAR_HEIGHT * WELCOME_MSG_SCALE;
    constant WELCOME_MSG_X : integer := (H_ACTIVE - WELCOME_MSG_WIDTH) / 2;

    ------------------------------------------------------------
    -- Menu screen geometry
    ------------------------------------------------------------

    -- MENU title
    constant MENU_TITLE_WIDTH : integer :=
        (MSG_MENU'length * CHAR_PITCH - CHAR_GAP)
        * MENU_TITLE_SCALE;
    constant MENU_TITLE_HEIGHT : integer := CHAR_HEIGHT * MENU_TITLE_SCALE;
    constant MENU_TITLE_X : integer := (H_ACTIVE - MENU_TITLE_WIDTH) / 2;

    -- Box positions: left column, right column, top row, bottom row
    constant MENU_LEFT_X : integer :=
        (H_ACTIVE - 2*MENU_BOX_WIDTH - MENU_BOX_GAP) / 2;
    constant MENU_RIGHT_X : integer :=
        MENU_LEFT_X + MENU_BOX_WIDTH + MENU_BOX_GAP;
    constant MENU_ROW_2_Y : integer :=
        MENU_ROW_1_Y + MENU_BOX_HEIGHT + MENU_BOX_GAP;

    -- Shared label geometry
    constant MENU_OPTION_HEIGHT : integer := CHAR_HEIGHT * MENU_OPTION_SCALE;
    constant MENU_OPTION_Y_OFFSET : integer :=
        (MENU_BOX_HEIGHT - MENU_OPTION_HEIGHT) / 2;

    -- PRACTICE, top left (P1 up)
    constant MENU_PRACTICE_WIDTH : integer :=
        (MSG_PRACTICE'length * CHAR_PITCH - CHAR_GAP)
        * MENU_OPTION_SCALE;
    constant MENU_PRACTICE_X : integer :=
        MENU_LEFT_X + (MENU_BOX_WIDTH - MENU_PRACTICE_WIDTH) / 2;
    constant MENU_PRACTICE_Y : integer := MENU_ROW_1_Y + MENU_OPTION_Y_OFFSET;

    -- VS COMPUTER, bottom left (P1 down)
    constant MENU_CPU_WIDTH : integer :=
        (MSG_VS_COMPUTER'length * CHAR_PITCH - CHAR_GAP)
        * MENU_OPTION_SCALE;
    constant MENU_CPU_X : integer :=
        MENU_LEFT_X + (MENU_BOX_WIDTH - MENU_CPU_WIDTH) / 2;
    constant MENU_CPU_Y : integer := MENU_ROW_2_Y + MENU_OPTION_Y_OFFSET;

    -- TWO PLAYER, top right (P2 up)
    constant MENU_TWO_WIDTH : integer :=
        (MSG_TWO_PLAYER'length * CHAR_PITCH - CHAR_GAP)
        * MENU_OPTION_SCALE;
    constant MENU_TWO_X : integer :=
        MENU_RIGHT_X + (MENU_BOX_WIDTH - MENU_TWO_WIDTH) / 2;
    constant MENU_TWO_Y : integer := MENU_ROW_1_Y + MENU_OPTION_Y_OFFSET;

    -- START, bottom right (P2 down)
    constant MENU_START_WIDTH : integer :=
        (MSG_START'length * CHAR_PITCH - CHAR_GAP)
        * MENU_OPTION_SCALE;
    constant MENU_START_X : integer :=
        MENU_RIGHT_X + (MENU_BOX_WIDTH - MENU_START_WIDTH) / 2;
    constant MENU_START_Y : integer := MENU_ROW_2_Y + MENU_OPTION_Y_OFFSET;

    -- HOLD ONE BUTTON message
    constant MENU_MSG_WIDTH : integer :=
        (MSG_SELECT'length * CHAR_PITCH - CHAR_GAP)
        * MENU_MSG_SCALE;
    constant MENU_MSG_HEIGHT : integer := CHAR_HEIGHT * MENU_MSG_SCALE;
    constant MENU_MSG_X : integer := (H_ACTIVE - MENU_MSG_WIDTH) / 2;


    ------------------------------------------------------------
    -- Shared scoreboard geometry
    ------------------------------------------------------------

    -- Height of the scoreboard above the top wall
    constant SCORE_AREA_HEIGHT : integer := TOP_WALL_Y;

    ------------------------------------------------------------
    -- Two-player scoreboard geometry
    ------------------------------------------------------------

    -- Score and colon dimensions
    constant TWO_SCORE_WIDTH : integer :=
        (COMP_SCORE_DIGITS * CHAR_PITCH - CHAR_GAP)
        * TWO_SCORE_SCALE;
    constant TWO_SCORE_HEIGHT : integer := CHAR_HEIGHT * TWO_SCORE_SCALE;
    constant TWO_COLON_WIDTH : integer := CHAR_WIDTH * TWO_SCORE_SCALE;
    constant TWO_SCORE_TOTAL_WIDTH : integer :=
        2*TWO_SCORE_WIDTH + TWO_COLON_WIDTH
        + 2*TWO_SCORE_GAP;

    -- Score and colon positions
    constant TWO_SCORE_Y : integer := (SCORE_AREA_HEIGHT - TWO_SCORE_HEIGHT)/2;
    constant TWO_LEFT_SCORE_X : integer := (H_ACTIVE - TWO_SCORE_TOTAL_WIDTH)/2;
    constant TWO_COLON_X : integer :=
        TWO_LEFT_SCORE_X + TWO_SCORE_WIDTH + TWO_SCORE_GAP;
    constant TWO_RIGHT_SCORE_X : integer :=
        TWO_COLON_X + TWO_COLON_WIDTH + TWO_SCORE_GAP;

    ------------------------------------------------------------
    -- Practice scoreboard geometry
    ------------------------------------------------------------

    -- Shared score dimensions and vertical position
    constant PRACTICE_SCORE_WIDTH : integer :=
        (PRACTICE_SCORE_DIGITS * CHAR_PITCH - CHAR_GAP)
        * PRACTICE_SCORE_SCALE;
    constant PRACTICE_SCORE_HEIGHT : integer := CHAR_HEIGHT * PRACTICE_SCORE_SCALE;
    constant PRACTICE_SCORE_Y : integer :=
        (SCORE_AREA_HEIGHT - PRACTICE_SCORE_HEIGHT)/2;

    -- CURRENT label and score
    constant PRACTICE_LEFT_LABEL_WIDTH : integer :=
        (MSG_CURRENT'length * CHAR_PITCH - CHAR_GAP)
        * PRACTICE_SCORE_SCALE;
    constant PRACTICE_LEFT_GROUP_WIDTH : integer :=
        PRACTICE_LEFT_LABEL_WIDTH + PRACTICE_LABEL_GAP
        + PRACTICE_SCORE_WIDTH;
    constant PRACTICE_LEFT_LABEL_X : integer :=
        PRACTICE_LEFT_CENTER - (PRACTICE_LEFT_GROUP_WIDTH + 1)/2;
    constant PRACTICE_LEFT_SCORE_X : integer :=
        PRACTICE_LEFT_LABEL_X + PRACTICE_LEFT_LABEL_WIDTH
        + PRACTICE_LABEL_GAP;

    -- BEST label and score
    constant PRACTICE_RIGHT_LABEL_WIDTH : integer :=
        (MSG_BEST'length * CHAR_PITCH - CHAR_GAP)
        * PRACTICE_SCORE_SCALE;
    constant PRACTICE_RIGHT_GROUP_WIDTH : integer :=
        PRACTICE_RIGHT_LABEL_WIDTH + PRACTICE_LABEL_GAP
        + PRACTICE_SCORE_WIDTH;
    constant PRACTICE_RIGHT_LABEL_X : integer :=
        PRACTICE_RIGHT_CENTER - (PRACTICE_RIGHT_GROUP_WIDTH + 1)/2;
    constant PRACTICE_RIGHT_SCORE_X : integer :=
        PRACTICE_RIGHT_LABEL_X + PRACTICE_RIGHT_LABEL_WIDTH
        + PRACTICE_LABEL_GAP;

    ------------------------------------------------------------
    -- Vs. computer scoreboard geometry
    ------------------------------------------------------------

    -- Shared score dimensions and vertical position
    constant CPU_SCORE_WIDTH : integer :=
        (COMP_SCORE_DIGITS * CHAR_PITCH - CHAR_GAP)
        * CPU_SCORE_SCALE;
    constant CPU_SCORE_HEIGHT : integer := CHAR_HEIGHT * CPU_SCORE_SCALE;
    constant CPU_SCORE_Y : integer := (SCORE_AREA_HEIGHT - CPU_SCORE_HEIGHT)/2;

    -- PLAYER label and score
    constant CPU_LEFT_LABEL_WIDTH : integer :=
        (MSG_PLAYER'length * CHAR_PITCH - CHAR_GAP)
        * CPU_SCORE_SCALE;
    constant CPU_LEFT_GROUP_WIDTH : integer :=
        CPU_LEFT_LABEL_WIDTH + CPU_LABEL_GAP
        + CPU_SCORE_WIDTH;
    constant CPU_LEFT_LABEL_X : integer :=
        CPU_LEFT_CENTER - (CPU_LEFT_GROUP_WIDTH + 1)/2;
    constant CPU_LEFT_SCORE_X : integer :=
        CPU_LEFT_LABEL_X + CPU_LEFT_LABEL_WIDTH
        + CPU_LABEL_GAP;

    -- CPU label and score
    constant CPU_RIGHT_LABEL_WIDTH : integer :=
        (MSG_CPU'length * CHAR_PITCH - CHAR_GAP)
        * CPU_SCORE_SCALE;
    constant CPU_RIGHT_GROUP_WIDTH : integer :=
        CPU_RIGHT_LABEL_WIDTH + CPU_LABEL_GAP
        + CPU_SCORE_WIDTH;
    constant CPU_RIGHT_LABEL_X : integer :=
        CPU_RIGHT_CENTER - (CPU_RIGHT_GROUP_WIDTH + 1)/2;
    constant CPU_RIGHT_SCORE_X : integer :=
        CPU_RIGHT_LABEL_X + CPU_RIGHT_LABEL_WIDTH
        + CPU_LABEL_GAP;

    ------------------------------------------------------------
    -- Center line geometry
    ------------------------------------------------------------

    -- Line boundaries and dash pitch
    constant GAME_NET_Y : integer := FIELD_TOP;
    constant GAME_NET_HEIGHT : integer := FIELD_HEIGHT;
    constant GAME_NET_X : integer := (H_ACTIVE - GAME_NET_WIDTH)/2;
    constant GAME_DASH_PITCH : integer := GAME_DASH_LENGTH + GAME_DASH_GAP;

    ------------------------------------------------------------
    -- Winner screen geometry
    ------------------------------------------------------------

    -- GAME OVER title
    constant WIN_TITLE_WIDTH : integer :=
        (MSG_GAME_OVER'length * CHAR_PITCH - CHAR_GAP)
        * WIN_TITLE_SCALE;
    constant WIN_TITLE_HEIGHT : integer := CHAR_HEIGHT * WIN_TITLE_SCALE;
    constant WIN_TITLE_X : integer := (H_ACTIVE - WIN_TITLE_WIDTH)/2;

    -- Shared winner message height
    constant WIN_TEXT_HEIGHT : integer := CHAR_HEIGHT * WIN_TEXT_SCALE;

    -- Shared geometry for PLAYER 1 WINS and PLAYER 2 WINS
    constant WIN_PLAYER_WIDTH : integer :=
        (MSG_PLAYER_1_WINS'length * CHAR_PITCH - CHAR_GAP)
        * WIN_TEXT_SCALE;
    constant WIN_PLAYER_X : integer := (H_ACTIVE - WIN_PLAYER_WIDTH)/2;

    -- YOU WIN message
    constant WIN_HUMAN_WIDTH : integer :=
        (MSG_YOU_WIN'length * CHAR_PITCH - CHAR_GAP)
        * WIN_TEXT_SCALE;
    constant WIN_HUMAN_X : integer := (H_ACTIVE - WIN_HUMAN_WIDTH)/2;

    -- CPU WINS message
    constant WIN_CPU_WIDTH : integer :=
        (MSG_CPU_WINS'length * CHAR_PITCH - CHAR_GAP)
        * WIN_TEXT_SCALE;
    constant WIN_CPU_X : integer := (H_ACTIVE - WIN_CPU_WIDTH)/2;

    -- FINAL SCORE label
    constant WIN_LABEL_WIDTH : integer :=
        (MSG_FINAL_SCORE'length * CHAR_PITCH - CHAR_GAP)
        * WIN_LABEL_SCALE;
    constant WIN_LABEL_HEIGHT : integer := CHAR_HEIGHT * WIN_LABEL_SCALE;
    constant WIN_LABEL_X : integer := (H_ACTIVE - WIN_LABEL_WIDTH)/2;

    -- Final score dimensions and positions
    constant WIN_SCORE_HEIGHT : integer := CHAR_HEIGHT * WIN_SCORE_SCALE;
    constant WIN_COLON_WIDTH : integer := CHAR_WIDTH * WIN_SCORE_SCALE;
    constant WIN_COLON_X : integer := (H_ACTIVE - WIN_COLON_WIDTH)/2;
    constant WIN_SCORE_WIDTH : integer :=
        (COMP_SCORE_DIGITS * CHAR_PITCH - CHAR_GAP)
        * WIN_SCORE_SCALE;
    constant WIN_SCORE_TOTAL_WIDTH : integer :=
        2 * WIN_SCORE_WIDTH + WIN_COLON_WIDTH
        + 2 * WIN_SCORE_GAP;
    constant WIN_LEFT_SCORE_X : integer := (H_ACTIVE - WIN_SCORE_TOTAL_WIDTH) / 2;
    constant WIN_RIGHT_SCORE_X : integer :=
        WIN_COLON_X + WIN_COLON_WIDTH + WIN_SCORE_GAP;

    -- HOLD ALL 4 FOR MENU message
    constant WIN_MSG_WIDTH : integer :=
        (MSG_RETURN_MENU'length * CHAR_PITCH - CHAR_GAP)
        * WIN_MSG_SCALE;
    constant WIN_MSG_HEIGHT : integer := CHAR_HEIGHT * WIN_MSG_SCALE;
    constant WIN_MSG_X : integer := (H_ACTIVE - WIN_MSG_WIDTH)/2;

end package screen_config_pkg;
