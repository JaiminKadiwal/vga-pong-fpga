use work.vga_config_pkg.all;
use work.game_types_pkg.all;

library IEEE;
use IEEE.std_logic_1164.all;

------------------------------------------------------------
-- EQUATIONS AND DESCRIPTIIONS
--
-- COORDINATE SYSTEM
-- All object positions reference their top-left corner.
--
-- GEOMETRY
-- Field dimension = Upper boundary - Lower boundary
-- Maximum object position = Field boundary - Object size
-- Centered position = (Min + Max - Object size) / 2
--
-- COLLISION GEOMETRY
-- Left contact X = Left paddle X + Paddle width
-- Right contact X = Right paddle X - Ball width
-- Practice limit X = Practice wall X - Ball width
--
-- PADDLE COLLISION REGIONS
-- Hit range = Paddle height + Ball height - 1
-- Hit offset = Ball Y + Ball height - 1 - Paddle Y
-- Region start = Round(Region index * Hit range / Regions)
--
-- FIXED-POINT REPRESENTATION
-- Position scale = 2 ** Fraction bits
-- Raw position = Pixel position * Position scale
-- Raw register width = Pixel width + Fraction bits
-- Pixel position = Floor(Raw position / Position scale)
--
-- BALL PHYSICS
-- Speed increases every HITS_PER_LEVEL paddle hits.
-- Speed level is limited to MAX_SPEED_LEVEL.
-- New Vx = Horizontal speed directed away from paddle
-- New Vy = Previous Vy + Region bend + Paddle influence
-- Region bend = Signed zone magnitude shifted right
-- Paddle influence = Paddle velocity * Nudge factor
-- Clamp Vy between -abs(Vx) and +abs(Vx).
--
-- TIMING
-- Frames = Duration in seconds * Nominal frame rate
------------------------------------------------------------

package game_config_pkg is 

    -- Playing field
    -- Score band above the top wall, nothing in the field ever overlaps it
    constant FIELD_TOP : integer := 32;
    constant FIELD_BOTTOM : integer := V_ACTIVE - 20;
    
    constant FIELD_LEFT : integer := 0;
    constant FIELD_RIGHT : integer := H_ACTIVE;
    
    constant FIELD_WIDTH : integer := FIELD_RIGHT - FIELD_LEFT;
    constant FIELD_HEIGHT : integer := FIELD_BOTTOM - FIELD_TOP;
    
    -- Wall geometry 
    constant WALL_THICKNESS : integer := 2;
    constant TOP_WALL_Y : integer := FIELD_TOP - WALL_THICKNESS; 
    constant BOTTOM_WALL_Y : integer := FIELD_BOTTOM; 
    
    
    
    -- Paddle geometry 
    constant PADDLE_WIDTH : integer := 12;
    constant PADDLE_HEIGHT : integer := 112;
    constant PADDLE_INSET : integer := 16;
    
    constant LEFT_PADDLE_X : integer := FIELD_LEFT + PADDLE_INSET;
    constant RIGHT_PADDLE_X : integer := 
        FIELD_RIGHT - PADDLE_INSET - PADDLE_WIDTH;
    
    constant PADDLE_MIN_Y : integer := FIELD_TOP;
    constant PADDLE_MAX_Y: integer := FIELD_BOTTOM - PADDLE_HEIGHT;

     -- Initial paddle position
    constant INIT_PADDLE_Y : integer :=
        (FIELD_TOP + FIELD_BOTTOM - PADDLE_HEIGHT) / 2;
    
    -- Paddle speeed 
    constant PADDLE_SPEED : integer := 8;
    
    -- Paddle signal widths
    constant PADDLE_Y_BITS : integer := 9;
    constant PADDLE_VEL_BITS : integer := 5;
    constant PADDLE_MAX_SPEED_BITS : integer := 4;
    
    
    
    -- Ball geometry 
    constant BALL_WIDTH : integer := 8;
    constant BALL_HEIGHT : integer := 8;
    constant BALL_MIN_Y : integer := FIELD_TOP;
    constant BALL_MAX_Y : integer := FIELD_BOTTOM - BALL_HEIGHT;
    
    -- Initial ball positions 
    constant INIT_BALL_X : integer := 
        (FIELD_LEFT + FIELD_RIGHT - BALL_WIDTH) / 2; 
    constant INIT_BALL_Y : integer := 
        (FIELD_TOP + FIELD_BOTTOM - BALL_HEIGHT) / 2; 
        
    -- Fixed point representation 
    constant FRACTION_BITS : integer := 4;
    constant POSITION_SCALE : integer := 2**FRACTION_BITS;

    -- Whole-pixel position widths
    constant BALL_X_BITS : integer := 11;
    constant BALL_Y_BITS : integer := 9;

    -- Internal fixed-point register widths
    constant BALL_X_RAW_BITS : integer := BALL_X_BITS + FRACTION_BITS;
    constant BALL_Y_RAW_BITS : integer := BALL_Y_BITS + FRACTION_BITS;
    constant BALL_VX_BITS : integer := 9;
    constant BALL_VY_BITS : integer := 10;

    -- Fixed-point initial positions
    constant INIT_BALL_X_RAW : integer := INIT_BALL_X * POSITION_SCALE;
    constant INIT_BALL_Y_RAW : integer := INIT_BALL_Y * POSITION_SCALE;

    -- Fixed-point vertical movement limits
    constant BALL_MIN_Y_RAW : integer := BALL_MIN_Y * POSITION_SCALE;
    constant BALL_MAX_Y_RAW : integer := BALL_MAX_Y * POSITION_SCALE;     
    
    
    
    
    -- Collision geometry
    -- Ball contact positions against paddles
    constant LEFT_PADDLE_FACE : integer := LEFT_PADDLE_X + PADDLE_WIDTH;
    constant RIGHT_PADDLE_FACE : integer := RIGHT_PADDLE_X - BALL_WIDTH;

    -- Practice wall
    constant PRACTICE_WALL_X : integer := FIELD_RIGHT - WALL_THICKNESS;
    constant PRACTICE_BALL_MAX_X : integer := PRACTICE_WALL_X - BALL_WIDTH;

    -- Scoring boundaries
    constant BALL_OUT_LEFT : integer := FIELD_LEFT - BALL_WIDTH;
    constant BALL_OUT_RIGHT : integer := FIELD_RIGHT;

    -- Paddle collision regions
    constant PADDLE_REGIONS : integer := 8;

    constant HIT_RANGE : integer :=
        PADDLE_HEIGHT + BALL_HEIGHT - 1;

    constant HIT_OFFSET_MAX : integer :=
        HIT_RANGE - 1;

    -- Region starting offsets
    -- Rounds to nearest, a half rounds down (zone 4 starts at 59, ball.md)
    constant ZONE_ROUND : integer := PADDLE_REGIONS/2 - 1;

    constant ZONE_0_START : integer := 0;

    constant ZONE_1_START : integer :=
        (1*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_2_START : integer :=
        (2*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_3_START : integer :=
        (3*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_4_START : integer :=
        (4*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_5_START : integer :=
        (5*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_6_START : integer :=
        (6*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;

    constant ZONE_7_START : integer :=
        (7*HIT_RANGE + ZONE_ROUND)/PADDLE_REGIONS;
      
    -- Same starts as a table, so the ball can loop over them
    type zone_start_t is array (0 to PADDLE_REGIONS-1) of integer;
    constant ZONE_START : zone_start_t := (
        ZONE_0_START, ZONE_1_START, ZONE_2_START, ZONE_3_START,
        ZONE_4_START, ZONE_5_START, ZONE_6_START, ZONE_7_START
    );

    -- Collision influence
    constant ZONE_BEND_SHIFT : integer := 1;

    -- Convert paddle movement into raw ball velocity
    constant PADDLE_NUDGE_DIVISOR : integer := 8;
    constant PADDLE_NUDGE_FACTOR : integer :=
        POSITION_SCALE / PADDLE_NUDGE_DIVISOR;              


     
    -- Speed progression
    constant MAX_SPEED_LEVEL : integer := 6;
    constant SPEED_LEVEL_BITS : integer := 3;
    constant HITS_PER_LEVEL  : integer := 5;
    constant HIT_COUNT_BITS : integer := 3;

    -- Velocity magnitudes in raw fixed-point units
    --
    ---- Horizontal velocity:
    -- Vx_raw = Vx_pixels_per_frame * POSITION_SCALE
    --
    -- Selected horizontal speeds (pixels/frame):
    -- 4.0, 6.0, 7.5, 8.5, 9.25, 9.75, 10.0
    --
    -- Vertical velocity:
    -- tan(theta) = Vy / Vx
    -- Vy_raw = round(Vx_raw * tan(theta))
    --
    -- Approximate nominal deflection ratios:
    -- Small:   Vy_raw = round(Vx_raw * 0.114)
    -- Medium:  Vy_raw = round(Vx_raw * 0.350)
    -- Large:   Vy_raw = round(Vx_raw * 0.630)
    -- Maximum: Vy_raw = Vx_raw
    --
    -- Approximate nominal angles:
    -- Small:    6.5 degrees
    -- Medium:  19.3 degrees
    -- Large:   32.2 degrees
    -- Maximum: 45.0 degrees
    --
    -- Velocity values are precomputed integer approximations,
    -- so, no runtime trigonometric calculations are required.
    --
    -- Speed progression:
    -- Speed level = min(Hit count / HITS_PER_LEVEL,
    --                   MAX_SPEED_LEVEL)
    -- Hit count above refers to cumulative paddle hits.
    
    -- Level | Horizontal | Small | Medium | Large
    --   0   |     64     |   7   |   22   |  40
    --   1   |     96     |  11   |   34   |  60
    --   2   |    120     |  14   |   42   |  75
    --   3   |    136     |  15   |   48   |  85
    --   4   |    148     |  17   |   52   |  93
    --   5   |    156     |  18   |   55   |  98
    --   6   |    160     |  18   |   56   | 101

    -- Speed level 0
    constant BALL_SPEED_0 : integer := 64;
    constant DY_SMALL_0   : integer := 7;
    constant DY_MEDIUM_0  : integer := 22;
    constant DY_LARGE_0   : integer := 40;

    -- Speed level 1
    constant BALL_SPEED_1 : integer := 96;
    constant DY_SMALL_1   : integer := 11;
    constant DY_MEDIUM_1  : integer := 34;
    constant DY_LARGE_1   : integer := 60;

    -- Speed level 2
    constant BALL_SPEED_2 : integer := 120;
    constant DY_SMALL_2   : integer := 14;
    constant DY_MEDIUM_2  : integer := 42;
    constant DY_LARGE_2   : integer := 75;

    -- Speed level 3
    constant BALL_SPEED_3 : integer := 136;
    constant DY_SMALL_3   : integer := 15;
    constant DY_MEDIUM_3  : integer := 48;
    constant DY_LARGE_3   : integer := 85;

    -- Speed level 4
    constant BALL_SPEED_4 : integer := 148;
    constant DY_SMALL_4   : integer := 17;
    constant DY_MEDIUM_4  : integer := 52;
    constant DY_LARGE_4   : integer := 93;

    -- Speed level 5
    constant BALL_SPEED_5 : integer := 156;
    constant DY_SMALL_5   : integer := 18;
    constant DY_MEDIUM_5  : integer := 55;
    constant DY_LARGE_5   : integer := 98;

    -- Speed level 6
    constant BALL_SPEED_6 : integer := 160;
    constant DY_SMALL_6   : integer := 18;
    constant DY_MEDIUM_6  : integer := 56;
    constant DY_LARGE_6   : integer := 101;



    -- Same speeds as tables, indexed by speed level
    -- Angle columns: 0 small, 1 medium, 2 large, 3 maximum (= horizontal)
    type level_table_t is array (0 to MAX_SPEED_LEVEL) of integer;
    type angle_row_t is array (0 to 3) of integer;
    type angle_table_t is array (0 to MAX_SPEED_LEVEL) of angle_row_t;

    constant BALL_SPEED : level_table_t := (
        BALL_SPEED_0, BALL_SPEED_1, BALL_SPEED_2, BALL_SPEED_3,
        BALL_SPEED_4, BALL_SPEED_5, BALL_SPEED_6
    );

    constant BALL_DY : angle_table_t := (
        (DY_SMALL_0, DY_MEDIUM_0, DY_LARGE_0, BALL_SPEED_0),
        (DY_SMALL_1, DY_MEDIUM_1, DY_LARGE_1, BALL_SPEED_1),
        (DY_SMALL_2, DY_MEDIUM_2, DY_LARGE_2, BALL_SPEED_2),
        (DY_SMALL_3, DY_MEDIUM_3, DY_LARGE_3, BALL_SPEED_3),
        (DY_SMALL_4, DY_MEDIUM_4, DY_LARGE_4, BALL_SPEED_4),
        (DY_SMALL_5, DY_MEDIUM_5, DY_LARGE_5, BALL_SPEED_5),
        (DY_SMALL_6, DY_MEDIUM_6, DY_LARGE_6, BALL_SPEED_6)
    );



    -- Computer opponent physics
    constant CPU_PADDLE_SPEED : integer := 5;
    constant CPU_REACTION_FRAMES : integer := 9;
    constant CPU_DEAD_ZONE : integer := 8;



    
    --Scoring rules 
    constant INIT_SCORE : integer := 0;
    constant WINNING_SCORE : integer := 7;
    constant MAX_SCORE : integer := 99;
    
    -- Serve logic
    constant SERVE_LEFT : std_logic := '0';
    constant SERVE_RIGHT : std_logic := '1';
    constant INIT_SERVE_DIR : std_logic := SERVE_LEFT;
    
    -- Initial serve direction and velocity 
    constant SERVE_VX_RAW : integer := BALL_SPEED_0;
    constant SERVE_VY_RAW : integer := DY_SMALL_0;
    constant INIT_SERVE_UP : std_logic := '0'; --flips every serve, never reset
    
    --Serve timing 
    constant SERVE_PAUSE_FRAMES : integer := (3*FRAME_RATE_HZ)/2;
    constant SERVE_COUNTER_BITS : integer := 7;
    
    -- Initial game values 
    constant INIT_SPEED_LEVEL : integer := 0;
    constant INIT_HIT_COUNT   : integer := 0;
    constant INIT_MENU_MODE : game_mode_t := TWO_PLAYER;
    
    
    
    
    -- Button control
    constant BUTTON_BITS : integer := 4;
    -- Physical button indices

    constant P1_UP_BIT   : integer := 0;
    constant P1_DOWN_BIT : integer := 1;
    constant P2_UP_BIT   : integer := 2;
    constant P2_DOWN_BIT : integer := 3;

    -- Button combinations
    -- Individual navigation buttons
    constant BTN_P1_UP : std_logic_vector(BUTTON_BITS-1 downto 0) := "0001";
    constant BTN_P1_DOWN : std_logic_vector(BUTTON_BITS-1 downto 0) := "0010";
    constant BTN_P2_UP : std_logic_vector(BUTTON_BITS-1 downto 0) := "0100";
    constant BTN_P2_DOWN : std_logic_vector(BUTTON_BITS-1 downto 0) := "1000";

    -- Both buttons on one controller
    constant BTN_P1_BOTH : std_logic_vector(BUTTON_BITS-1 downto 0) := "0011";
    constant BTN_P2_BOTH : std_logic_vector(BUTTON_BITS-1 downto 0) := "1100";

    -- Both buttons on both controllers
    constant BTN_ALL : std_logic_vector(BUTTON_BITS-1 downto 0) := "1111";
    constant BTN_RELEASED : std_logic_vector(BUTTON_BITS-1 downto 0) := "0000";

    -- Button timing
    constant SELECT_HOLD_FRAMES : integer := FRAME_RATE_HZ;
    constant EXIT_HOLD_FRAMES : integer := FRAME_RATE_HZ;
    constant HOLD_COUNTER_BITS : integer := 8;

    
end package game_config_pkg;