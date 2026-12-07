
library IEEE;
use IEEE.std_logic_1164.all;

package graphics_pkg is

    -- Character dimensions
    constant CHAR_WIDTH  : integer := 5;
    constant CHAR_HEIGHT : integer := 7;

    type bitmap_t is array (0 to CHAR_HEIGHT-1)
        of std_logic_vector(CHAR_WIDTH-1 downto 0);

    -- Found that range <> allows you to store elements of
    -- different sizses in the array
    type message_t is array (natural range <>) of bitmap_t;
    
    -- Digits
    constant DIGIT_0 : bitmap_t := (
        "01110",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01110"
    );

    constant DIGIT_1 : bitmap_t := (
        "00100",
        "01100",
        "00100",
        "00100",
        "00100",
        "00100",
        "01110"
    );

    constant DIGIT_2 : bitmap_t := (
        "01110",
        "10001",
        "00001",
        "00010",
        "00100",
        "01000",
        "11111"
    );

    constant DIGIT_3 : bitmap_t := (
        "11110",
        "00001",
        "00001",
        "01110",
        "00001",
        "00001",
        "11110"
    );

    constant DIGIT_4 : bitmap_t := (
        "00010",
        "00110",
        "01010",
        "10010",
        "11111",
        "00010",
        "00010"
    );

    constant DIGIT_5 : bitmap_t := (
        "11111",
        "10000",
        "10000",
        "11110",
        "00001",
        "00001",
        "11110"
    );

    constant DIGIT_6 : bitmap_t := (
        "01110",
        "10000",
        "10000",
        "11110",
        "10001",
        "10001",
        "01110"
    );

    constant DIGIT_7 : bitmap_t := (
        "11111",
        "00001",
        "00010",
        "00100",
        "01000",
        "01000",
        "01000"
    );

    constant DIGIT_8 : bitmap_t := (
        "01110",
        "10001",
        "10001",
        "01110",
        "10001",
        "10001",
        "01110"
    );

    constant DIGIT_9 : bitmap_t := (
        "01110",
        "10001",
        "10001",
        "01111",
        "00001",
        "00001",
        "01110"
    );

    -- Letters
    constant CHAR_A : bitmap_t := (
        "01110",
        "10001",
        "10001",
        "11111",
        "10001",
        "10001",
        "10001"
    );

    constant CHAR_B : bitmap_t := (
        "11110",
        "10001",
        "10001",
        "11110",
        "10001",
        "10001",
        "11110"
    );

    constant CHAR_C : bitmap_t := (
        "01110",
        "10001",
        "10000",
        "10000",
        "10000",
        "10001",
        "01110"
    );

    constant CHAR_D : bitmap_t := (
        "11110",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "11110"
    );

    constant CHAR_E : bitmap_t := (
        "11111",
        "10000",
        "10000",
        "11110",
        "10000",
        "10000",
        "11111"
    );

    constant CHAR_F : bitmap_t := (
        "11111",
        "10000",
        "10000",
        "11110",
        "10000",
        "10000",
        "10000"
    );

    constant CHAR_G : bitmap_t := (
        "01110",
        "10001",
        "10000",
        "10111",
        "10001",
        "10001",
        "01110"
    );

    constant CHAR_H : bitmap_t := (
        "10001",
        "10001",
        "10001",
        "11111",
        "10001",
        "10001",
        "10001"
    );

    constant CHAR_I : bitmap_t := (
        "01110",
        "00100",
        "00100",
        "00100",
        "00100",
        "00100",
        "01110"
    );

    constant CHAR_L : bitmap_t := (
        "10000",
        "10000",
        "10000",
        "10000",
        "10000",
        "10000",
        "11111"
    );

    constant CHAR_M : bitmap_t := (
        "10001",
        "11011",
        "10101",
        "10101",
        "10001",
        "10001",
        "10001"
    );

    constant CHAR_N : bitmap_t := (
        "10001",
        "11001",
        "10101",
        "10011",
        "10001",
        "10001",
        "10001"
    );

    constant CHAR_O : bitmap_t := (
        "01110",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01110"
    );

    constant CHAR_P : bitmap_t := (
        "11110",
        "10001",
        "10001",
        "11110",
        "10000",
        "10000",
        "10000"
    );

    constant CHAR_R : bitmap_t := (
        "11110",
        "10001",
        "10001",
        "11110",
        "10100",
        "10010",
        "10001"
    );

    constant CHAR_S : bitmap_t := (
        "01111",
        "10000",
        "10000",
        "01110",
        "00001",
        "00001",
        "11110"
    );

    constant CHAR_T : bitmap_t := (
        "11111",
        "00100",
        "00100",
        "00100",
        "00100",
        "00100",
        "00100"
    );

    constant CHAR_U : bitmap_t := (
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01110"
    );

    constant CHAR_V : bitmap_t := (
        "10001",
        "10001",
        "10001",
        "10001",
        "10001",
        "01010",
        "00100"
    );

    constant CHAR_W : bitmap_t := (
        "10001",
        "10001",
        "10001",
        "10101",
        "10101",
        "11011",
        "10001"
    );

    constant CHAR_Y : bitmap_t := (
        "10001",
        "10001",
        "01010",
        "00100",
        "00100",
        "00100",
        "00100"
    );

    -- Symbols
    constant CHAR_BLANK : bitmap_t := (
        "00000",
        "00000",
        "00000",
        "00000",
        "00000",
        "00000",
        "00000"
    );
    
    constant CHAR_COLON : bitmap_t := (
        "00000",
        "00000",
        "00100",
        "00000",
        "00100",
        "00000",
        "00000"
    );
    
    -- Arrays of CHARS to form messages 
    
    -- Welcome screen messages
    constant MSG_PONG : message_t(0 to 3) := (
        CHAR_P, CHAR_O, CHAR_N, CHAR_G
    );

    constant MSG_PRESS_BUTTON : message_t(0 to 15) := (
        CHAR_P, CHAR_R, CHAR_E, CHAR_S, CHAR_S,
        CHAR_BLANK,
        CHAR_A, CHAR_N, CHAR_Y,
        CHAR_BLANK,
        CHAR_B, CHAR_U, CHAR_T, CHAR_T, CHAR_O, CHAR_N
    );

    -- Menu screen messages
    constant MSG_MENU : message_t(0 to 3) := (
        CHAR_M, CHAR_E, CHAR_N, CHAR_U
    );

    constant MSG_SINGLE_PLAYER : message_t(0 to 12) := (
        CHAR_S, CHAR_I, CHAR_N, CHAR_G, CHAR_L, CHAR_E,
        CHAR_BLANK,
        CHAR_P, CHAR_L, CHAR_A, CHAR_Y, CHAR_E, CHAR_R
    );

    constant MSG_TWO_PLAYER : message_t(0 to 9) := (
        CHAR_T, CHAR_W, CHAR_O,
        CHAR_BLANK,
        CHAR_P, CHAR_L, CHAR_A, CHAR_Y, CHAR_E, CHAR_R
    );

    constant MSG_VS_COMPUTER : message_t(0 to 10) := (
        CHAR_V, CHAR_S,
        CHAR_BLANK,
        CHAR_C, CHAR_O, CHAR_M, CHAR_P,
        CHAR_U, CHAR_T, CHAR_E, CHAR_R
    );

    constant MSG_SELECT : message_t(0 to 18) := (
        CHAR_H, CHAR_O, CHAR_L, CHAR_D,
        CHAR_BLANK,
        CHAR_B, CHAR_O, CHAR_T, CHAR_H,
        CHAR_BLANK,
        CHAR_T, CHAR_O,
        CHAR_BLANK,
        CHAR_S, CHAR_E, CHAR_L, CHAR_E, CHAR_C, CHAR_T
    );

    -- Gameplay labels
    constant MSG_CURRENT : message_t(0 to 6) := (
        CHAR_C, CHAR_U, CHAR_R, CHAR_R,
        CHAR_E, CHAR_N, CHAR_T
    );

    constant MSG_BEST : message_t(0 to 3) := (
        CHAR_B, CHAR_E, CHAR_S, CHAR_T
    );

    constant MSG_PLAYER : message_t(0 to 5) := (
        CHAR_P, CHAR_L, CHAR_A, CHAR_Y, CHAR_E, CHAR_R
    );

    constant MSG_CPU : message_t(0 to 2) := (
        CHAR_C, CHAR_P, CHAR_U
    );

    -- Winner screen messages
    constant MSG_GAME_OVER : message_t(0 to 8) := (
        CHAR_G, CHAR_A, CHAR_M, CHAR_E,
        CHAR_BLANK,
        CHAR_O, CHAR_V, CHAR_E, CHAR_R
    );

    constant MSG_PLAYER_1_WINS : message_t(0 to 12) := (
        CHAR_P, CHAR_L, CHAR_A, CHAR_Y, CHAR_E, CHAR_R,
        CHAR_BLANK,
        DIGIT_1,
        CHAR_BLANK,
        CHAR_W, CHAR_I, CHAR_N, CHAR_S
    );

    constant MSG_PLAYER_2_WINS : message_t(0 to 12) := (
        CHAR_P, CHAR_L, CHAR_A, CHAR_Y, CHAR_E, CHAR_R,
        CHAR_BLANK,
        DIGIT_2,
        CHAR_BLANK,
        CHAR_W, CHAR_I, CHAR_N, CHAR_S
    );

    constant MSG_YOU_WIN : message_t(0 to 6) := (
        CHAR_Y, CHAR_O, CHAR_U,
        CHAR_BLANK,
        CHAR_W, CHAR_I, CHAR_N
    );

    constant MSG_CPU_WINS : message_t(0 to 7) := (
        CHAR_C, CHAR_P, CHAR_U,
        CHAR_BLANK,
        CHAR_W, CHAR_I, CHAR_N, CHAR_S
    );

    constant MSG_FINAL_SCORE : message_t(0 to 10) := (
        CHAR_F, CHAR_I, CHAR_N, CHAR_A, CHAR_L,
        CHAR_BLANK,
        CHAR_S, CHAR_C, CHAR_O, CHAR_R, CHAR_E
    );

    constant MSG_RETURN_MENU : message_t(0 to 21) := (
        CHAR_H, CHAR_O, CHAR_L, CHAR_D,
        CHAR_BLANK,
        CHAR_T, CHAR_O,
        CHAR_BLANK,
        CHAR_R, CHAR_E, CHAR_T, CHAR_U, CHAR_R, CHAR_N,
        CHAR_BLANK,
        CHAR_T, CHAR_O,
        CHAR_BLANK,
        CHAR_M, CHAR_E, CHAR_N, CHAR_U
    );
    
    -- Storing numbers as one array
    constant DIGIT_FONT : message_t(0 to 9) := (
        DIGIT_0, DIGIT_1, DIGIT_2, DIGIT_3, DIGIT_4,
        DIGIT_5, DIGIT_6, DIGIT_7, DIGIT_8, DIGIT_9
    );

end package graphics_pkg;
