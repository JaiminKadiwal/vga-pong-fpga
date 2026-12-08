-- game_fsm
-- Welcome, menu, serve, play, winner. Times button holds and the serve pause, decides what each
-- ball event means, and owns every serve rule.
-- Design: docs/game_fsm.md
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.game_types_pkg.all;
use work.game_config_pkg.all;

entity game_fsm is
    port (
        clk : in std_logic;
        locked : in std_logic; --0 = clock not stable, stay on the welcome screen
        start : in std_logic; --ball's done, one update per frame
        events : in ball_events_t; --only valid with start
        held : in std_logic_vector(BUTTON_BITS-1 downto 0); --0 P1 up, 1 P1 down, 2 P2 up, 3 P2 down
        freeze_paddles : out std_logic;
        freeze_ball : out std_logic;
        recenter : out std_logic; --pulse, paddles back to the middle
        serve : out std_logic; --pulse, ball back to the center at start speed
        serve_dir : out std_logic; --0 toward left, 1 toward right
        serve_up : out std_logic; --1 serve goes up, 0 down
        right_is_wall : out std_logic; --practice only
        mode : out game_mode_t;
        ui : out ui_state_t
    );
end entity;

architecture arch of game_fsm is
    type state_t is (ST_WELCOME, ST_MENU, ST_SERVE, ST_PLAY, ST_WINNER);
    signal state : state_t := ST_WELCOME;

    signal menu_sel : game_mode_t := INIT_MENU_MODE; --2 PLAYER is picked at power-up
    signal mode_r : game_mode_t := INIT_MENU_MODE;
    signal score_l, score_r : unsigned(SCORE_BITS-1 downto 0) := (others => '0'); --practice: streak, best
    signal winner_r : std_logic := '0'; --0 left, 1 right
    signal serve_dir_r : std_logic := INIT_SERVE_DIR;
    signal serve_up_r : std_logic := INIT_SERVE_UP; --flips every serve, never reset

    signal pause_cnt : unsigned(SERVE_COUNTER_BITS-1 downto 0) := (others => '0'); --serve pause
    signal hold_cnt : unsigned(HOLD_COUNTER_BITS-1 downto 0) := (others => '0'); --button hold, stops at the top
    signal held_last : std_logic_vector(BUTTON_BITS-1 downto 0) := BTN_RELEASED; --pattern from last update
    signal wait_release : std_logic := '0'; --1 = buttons do nothing until all are let go
    signal holding : std_logic; --same pattern as last update, and it counts
    signal select_done, exit_done : std_logic; --hold just reached its length, fires once per hold

    -- true when exactly one button is down (menu only acts on these)
    function one_button(b : std_logic_vector(BUTTON_BITS-1 downto 0)) return boolean is
    begin
        return b = BTN_P1_UP or b = BTN_P1_DOWN or b = BTN_P2_UP or b = BTN_P2_DOWN;
    end function;

begin
    holding <= '1' when (wait_release = '0') and (held /= BTN_RELEASED) and (held = held_last) else '0';

    -- Same pattern held for this many updates in a row, this one included
    select_done <= '1' when (holding = '1') and (hold_cnt = SELECT_HOLD_FRAMES - 1) else '0';
    exit_done <= '1' when (holding = '1') and (hold_cnt = EXIT_HOLD_FRAMES - 1) else '0';

    process (clk)
    begin
        if rising_edge(clk) then
            recenter <= '0'; --pulses, high for one clock only
            serve <= '0';

            if locked = '0' then
                state <= ST_WELCOME;
            elsif start = '1' then
                -- Hold counter, same in every state
                if wait_release = '1' then
                    if held = BTN_RELEASED then
                        wait_release <= '0';
                    end if;
                    hold_cnt <= (others => '0');
                elsif (held /= held_last) or (held = BTN_RELEASED) then
                    hold_cnt <= to_unsigned(1, hold_cnt'length); --first update with this pattern
                elsif hold_cnt /= 2 ** HOLD_COUNTER_BITS - 1 then
                    hold_cnt <= hold_cnt + 1;
                end if;
                held_last <= held;

                case state is
                    when ST_WELCOME =>
                        if (wait_release = '0') and (held /= BTN_RELEASED) then --any button, no hold
                            state <= ST_MENU;
                            wait_release <= '1'; --this press can't act in the menu
                        end if;

                    when ST_MENU =>
                        if (select_done = '1') and one_button(held) then
                            wait_release <= '1';
                            if held(P2_DOWN_BIT) = '1' then --START: new match
                                state <= ST_SERVE;
                                mode_r <= menu_sel;
                                score_l <= (others => '0');
                                score_r <= (others => '0');
                                pause_cnt <= (others => '0');
                                serve_dir_r <= INIT_SERVE_DIR; --first serve toward P1
                                recenter <= '1';
                                serve <= '1';
                            elsif held(P1_UP_BIT) = '1' then
                                menu_sel <= PRACTICE;
                            elsif held(P1_DOWN_BIT) = '1' then
                                menu_sel <= VS_COMPUTER;
                            else
                                menu_sel <= TWO_PLAYER;
                            end if;
                        end if;

                    when ST_SERVE =>
                        if (exit_done = '1') and (held = BTN_ALL) then --exit
                            state <= ST_MENU;
                            wait_release <= '1';
                        elsif pause_cnt = SERVE_PAUSE_FRAMES - 1 then
                            state <= ST_PLAY;
                        else
                            pause_cnt <= pause_cnt + 1;
                        end if;

                    when ST_PLAY =>
                        if (exit_done = '1') and (held = BTN_ALL) then --exit
                            state <= ST_MENU;
                            wait_release <= '1';
                        elsif (events.out_left = '1') or (events.out_right = '1') then
                            -- Score
                            if mode_r = PRACTICE then
                                if score_l > score_r then --keep the best streak
                                    score_r <= score_l;
                                end if;
                                score_l <= (others => '0'); --a miss ends the streak
                            elsif events.out_right = '1' then
                                score_l <= score_l + 1; --point for left
                            else
                                score_r <= score_r + 1; --point for right
                            end if;

                            -- Next state. Scores still hold the old value here, so 6 means this point makes 7
                            if (mode_r /= PRACTICE) and
                                (((events.out_right = '1') and (score_l = WINNING_SCORE - 1)) or
                                ((events.out_left = '1') and (score_r = WINNING_SCORE - 1))) then
                                state <= ST_WINNER;
                                winner_r <= events.out_left; --out on the left means right won
                                wait_release <= '1'; --a hold from play can't skip this screen
                            else
                                state <= ST_SERVE;
                                serve <= '1';
                                serve_dir_r <= events.out_right; --toward whoever lost the point
                                serve_up_r <= not serve_up_r;
                                pause_cnt <= (others => '0');
                            end if;
                        elsif (events.paddle_hit = '1') and (mode_r = PRACTICE) then
                            if score_l < MAX_SCORE then
                                score_l <= score_l + 1; --streak grows, stops at 99
                            end if;
                        end if;

                    when ST_WINNER =>
                        if (exit_done = '1') and (held = BTN_ALL) then
                            state <= ST_MENU;
                            wait_release <= '1';
                        end if;
                end case;
            end if;

            -- Outputs, registered from the state above (one clock behind it)
            case state is
                when ST_WELCOME =>
                    freeze_paddles <= '1';
                    freeze_ball <= '1';
                    ui.screen <= WELCOME;
                when ST_MENU =>
                    freeze_paddles <= '1';
                    freeze_ball <= '1';
                    ui.screen <= MENU;
                when ST_SERVE =>
                    freeze_paddles <= '0'; --players can line up
                    freeze_ball <= '1';
                    ui.screen <= GAME;
                when ST_PLAY =>
                    freeze_paddles <= '0';
                    freeze_ball <= '0';
                    ui.screen <= GAME;
                when ST_WINNER =>
                    freeze_paddles <= '1';
                    freeze_ball <= '1';
                    ui.screen <= WINNER;
            end case;

            if mode_r = PRACTICE then
                right_is_wall <= '1';
            else
                right_is_wall <= '0';
            end if;

            serve_dir <= serve_dir_r;
            serve_up <= serve_up_r;
            mode <= mode_r;
            ui.menu_sel <= menu_sel;
            ui.mode <= mode_r;
            ui.score_l <= score_l;
            ui.score_r <= score_r;
            ui.winner <= winner_r;
        end if;
    end process;
end architecture;
