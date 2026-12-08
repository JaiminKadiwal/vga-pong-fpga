-- renderer
-- Picks the color of every pixel from the beam position, the paddles, the ball and ui.
-- 2 stages: (1) is each object on this pixel, (2) pick the color. Syncs delayed 2 to match.
-- Design: docs/renderer.md
-- Ports and timing: docs/interfaces.md

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.vga_config_pkg.all;
use work.game_types_pkg.all;
use work.game_config_pkg.all;
use work.graphics_pkg.all;
use work.screen_config_pkg.all;

entity renderer is
    port (
        clk : in std_logic;
        hcount, vcount : in unsigned(9 downto 0); --from vga_timing, all on the same clock
        hsync, vsync, blank : in std_logic;
        ui : in ui_state_t;
        paddle_l_y, paddle_r_y : in unsigned(PADDLE_Y_BITS-1 downto 0);
        ball_x : in signed(BALL_X_BITS-1 downto 0); --can be off screen when it scores
        ball_y : in unsigned(BALL_Y_BITS-1 downto 0);
        red, green, blue : out std_logic_vector(1 downto 0);
        hsync_o, vsync_o : out std_logic --delayed 2 clocks, same as the color
    );
end entity;

architecture arch of renderer is
    constant MSG_COLON : message_t(0 to 0) := (0 => CHAR_COLON);

    -- Score digits as one-letter or two-letter messages
    signal l_one, r_one : message_t(0 to 0) := (0 => DIGIT_0);
    signal l_two, r_two : message_t(0 to 1) := (DIGIT_0, DIGIT_0); --practice: tens, ones
    signal win_msg : message_t(0 to 12) := MSG_PLAYER_1_WINS;

    -- Stage 1: one bit per object
    signal top_wall, bot_wall, prac_wall, net, pad_l, pad_r, ball_on : std_logic := '0';
    signal box_fill : std_logic_vector(3 downto 0) := (others => '0'); --0 PRACTICE, 1 VS COMPUTER, 2 TWO PLAYER, 3 START
    signal box_edge : std_logic_vector(3 downto 0) := (others => '0');
    signal hsync_1, vsync_1, blank_1 : std_logic := '1';

    -- Stage 1 text, one bit per line of text
    signal t_pong, t_press : std_logic;
    signal t_menu, t_prac, t_cpu, t_two, t_start, t_hold : std_logic;
    signal t_2l, t_2c, t_2r : std_logic;
    signal t_cur, t_curn, t_best, t_bestn : std_logic;
    signal t_ply, t_plyn, t_cpul, t_cpun : std_logic;
    signal t_over, t_pwin, t_you, t_cpuw, t_final, t_wl, t_wc, t_wr, t_ret : std_logic;

    -- Stage 2
    signal fg : std_logic; --1 = draw this pixel
    signal sel_box : std_logic; --pixel is inside the highlighted menu box
    signal menu_text : std_logic;

    signal h_s : signed(BALL_X_BITS-1 downto 0);

    -- Tens digit of 0 to 99, compares only
    function tens_of(n : unsigned) return natural is
        variable t : natural range 0 to 9 := 0;
    begin
        for i in 1 to 9 loop
            if n >= 10 * i then
                t := i;
            end if;
        end loop;
        return t;
    end function;

    function ones_of(n : unsigned) return natural is
    begin
        return to_integer(n) - 10 * tens_of(n);
    end function;

    -- Pixel inside a rectangle (right and bottom edges not included)
    function in_rect(h, v : unsigned; x, y, w, hh : integer) return std_logic is
    begin
        if (h >= x) and (h < x + w) and (v >= y) and (v < y + hh) then
            return '1';
        end if;
        return '0';
    end function;

    -- Pixel on the outline of a rectangle
    function on_edge(h, v : unsigned; x, y, w, hh, b : integer) return std_logic is
    begin
        if (in_rect(h, v, x, y, w, hh) = '1') and
           (in_rect(h, v, x + b, y + b, w - 2*b, hh - 2*b) = '0') then
            return '1';
        end if;
        return '0';
    end function;

begin
    h_s <= signed(resize(hcount, BALL_X_BITS));

    -- Digits and winner line, from ui (changes once per frame)
    process (clk)
    begin
        if rising_edge(clk) then
            l_one(0) <= DIGIT_FONT(ones_of(ui.score_l));
            r_one(0) <= DIGIT_FONT(ones_of(ui.score_r));
            l_two <= (DIGIT_FONT(tens_of(ui.score_l)), DIGIT_FONT(ones_of(ui.score_l)));
            r_two <= (DIGIT_FONT(tens_of(ui.score_r)), DIGIT_FONT(ones_of(ui.score_r)));
            if ui.winner = '0' then
                win_msg <= MSG_PLAYER_1_WINS;
            else
                win_msg <= MSG_PLAYER_2_WINS;
            end if;
        end if;
    end process;

    -- Stage 1: shapes
    process (clk)
    begin
        if rising_edge(clk) then
            top_wall <= in_rect(hcount, vcount, 0, TOP_WALL_Y, H_ACTIVE, WALL_THICKNESS);
            bot_wall <= in_rect(hcount, vcount, 0, BOTTOM_WALL_Y, H_ACTIVE, WALL_THICKNESS);
            prac_wall <= in_rect(hcount, vcount, PRACTICE_WALL_X, FIELD_TOP, WALL_THICKNESS, FIELD_HEIGHT);

            -- Dashed net: lit for the first DASH_LENGTH rows of every pitch
            if (in_rect(hcount, vcount, GAME_NET_X, GAME_NET_Y, GAME_NET_WIDTH, GAME_NET_HEIGHT) = '1') and
               (((vcount - GAME_NET_Y) mod GAME_DASH_PITCH) < GAME_DASH_LENGTH) then
                net <= '1';
            else
                net <= '0';
            end if;

            -- Paddles, 1 bit wider so y + height can't wrap
            if (hcount >= LEFT_PADDLE_X) and (hcount < LEFT_PADDLE_X + PADDLE_WIDTH) and
               (vcount >= paddle_l_y) and (vcount < resize(paddle_l_y, 10) + PADDLE_HEIGHT) then
                pad_l <= '1';
            else
                pad_l <= '0';
            end if;
            if (hcount >= RIGHT_PADDLE_X) and (hcount < RIGHT_PADDLE_X + PADDLE_WIDTH) and
               (vcount >= paddle_r_y) and (vcount < resize(paddle_r_y, 10) + PADDLE_HEIGHT) then
                pad_r <= '1';
            else
                pad_r <= '0';
            end if;

            -- Ball, x is signed (it can be past either edge)
            if (h_s >= ball_x) and (h_s < ball_x + BALL_WIDTH) and
               (vcount >= ball_y) and (vcount < resize(ball_y, 10) + BALL_HEIGHT) then
                ball_on <= '1';
            else
                ball_on <= '0';
            end if;

            -- Menu boxes, same order as the buttons
            box_fill(0) <= in_rect(hcount, vcount, MENU_LEFT_X, MENU_ROW_1_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT);
            box_fill(1) <= in_rect(hcount, vcount, MENU_LEFT_X, MENU_ROW_2_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT);
            box_fill(2) <= in_rect(hcount, vcount, MENU_RIGHT_X, MENU_ROW_1_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT);
            box_fill(3) <= in_rect(hcount, vcount, MENU_RIGHT_X, MENU_ROW_2_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT);
            box_edge(0) <= on_edge(hcount, vcount, MENU_LEFT_X, MENU_ROW_1_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT, MENU_ROW_BORDER);
            box_edge(1) <= on_edge(hcount, vcount, MENU_LEFT_X, MENU_ROW_2_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT, MENU_ROW_BORDER);
            box_edge(2) <= on_edge(hcount, vcount, MENU_RIGHT_X, MENU_ROW_1_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT, MENU_ROW_BORDER);
            box_edge(3) <= on_edge(hcount, vcount, MENU_RIGHT_X, MENU_ROW_2_Y, MENU_BOX_WIDTH, MENU_BOX_HEIGHT, MENU_ROW_BORDER);

            hsync_1 <= hsync;
            vsync_1 <= vsync;
            blank_1 <= blank;
        end if;
    end process;

    -- Stage 1: text. Each line of text gets its own counters.
    -- Welcome
    u_pong : entity work.text_draw
        generic map (X => WELCOME_TITLE_X, Y => WELCOME_TITLE_Y, SCALE => WELCOME_TITLE_SCALE, LEN => MSG_PONG'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_PONG, lit => t_pong);
    u_press : entity work.text_draw
        generic map (X => WELCOME_MSG_X, Y => WELCOME_MSG_Y, SCALE => WELCOME_MSG_SCALE, LEN => MSG_PRESS_BUTTON'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_PRESS_BUTTON, lit => t_press);

    -- Menu
    u_menu : entity work.text_draw
        generic map (X => MENU_TITLE_X, Y => MENU_TITLE_Y, SCALE => MENU_TITLE_SCALE, LEN => MSG_MENU'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_MENU, lit => t_menu);
    u_prac : entity work.text_draw
        generic map (X => MENU_PRACTICE_X, Y => MENU_PRACTICE_Y, SCALE => MENU_OPTION_SCALE, LEN => MSG_PRACTICE'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_PRACTICE, lit => t_prac);
    u_cpu : entity work.text_draw
        generic map (X => MENU_CPU_X, Y => MENU_CPU_Y, SCALE => MENU_OPTION_SCALE, LEN => MSG_VS_COMPUTER'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_VS_COMPUTER, lit => t_cpu);
    u_two : entity work.text_draw
        generic map (X => MENU_TWO_X, Y => MENU_TWO_Y, SCALE => MENU_OPTION_SCALE, LEN => MSG_TWO_PLAYER'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_TWO_PLAYER, lit => t_two);
    u_start : entity work.text_draw
        generic map (X => MENU_START_X, Y => MENU_START_Y, SCALE => MENU_OPTION_SCALE, LEN => MSG_START'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_START, lit => t_start);
    u_hold : entity work.text_draw
        generic map (X => MENU_MSG_X, Y => MENU_MSG_Y, SCALE => MENU_MSG_SCALE, LEN => MSG_SELECT'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_SELECT, lit => t_hold);

    -- Game, 2 player: "3 : 5"
    u_2l : entity work.text_draw
        generic map (X => TWO_LEFT_SCORE_X, Y => TWO_SCORE_Y, SCALE => TWO_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => l_one, lit => t_2l);
    u_2c : entity work.text_draw
        generic map (X => TWO_COLON_X, Y => TWO_SCORE_Y, SCALE => TWO_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_COLON, lit => t_2c);
    u_2r : entity work.text_draw
        generic map (X => TWO_RIGHT_SCORE_X, Y => TWO_SCORE_Y, SCALE => TWO_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => r_one, lit => t_2r);

    -- Game, practice: "CURRENT 12   BEST 24"
    u_cur : entity work.text_draw
        generic map (X => PRACTICE_LEFT_LABEL_X, Y => PRACTICE_SCORE_Y, SCALE => PRACTICE_SCORE_SCALE, LEN => MSG_CURRENT'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_CURRENT, lit => t_cur);
    u_curn : entity work.text_draw
        generic map (X => PRACTICE_LEFT_SCORE_X, Y => PRACTICE_SCORE_Y, SCALE => PRACTICE_SCORE_SCALE, LEN => 2)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => l_two, lit => t_curn);
    u_best : entity work.text_draw
        generic map (X => PRACTICE_RIGHT_LABEL_X, Y => PRACTICE_SCORE_Y, SCALE => PRACTICE_SCORE_SCALE, LEN => MSG_BEST'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_BEST, lit => t_best);
    u_bestn : entity work.text_draw
        generic map (X => PRACTICE_RIGHT_SCORE_X, Y => PRACTICE_SCORE_Y, SCALE => PRACTICE_SCORE_SCALE, LEN => 2)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => r_two, lit => t_bestn);

    -- Game, vs computer: "PLAYER 3   CPU 5"
    u_ply : entity work.text_draw
        generic map (X => CPU_LEFT_LABEL_X, Y => CPU_SCORE_Y, SCALE => CPU_SCORE_SCALE, LEN => MSG_PLAYER'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_PLAYER, lit => t_ply);
    u_plyn : entity work.text_draw
        generic map (X => CPU_LEFT_SCORE_X, Y => CPU_SCORE_Y, SCALE => CPU_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => l_one, lit => t_plyn);
    u_cpul : entity work.text_draw
        generic map (X => CPU_RIGHT_LABEL_X, Y => CPU_SCORE_Y, SCALE => CPU_SCORE_SCALE, LEN => MSG_CPU'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_CPU, lit => t_cpul);
    u_cpun : entity work.text_draw
        generic map (X => CPU_RIGHT_SCORE_X, Y => CPU_SCORE_Y, SCALE => CPU_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => r_one, lit => t_cpun);

    -- Winner
    u_over : entity work.text_draw
        generic map (X => WIN_TITLE_X, Y => WIN_TITLE_Y, SCALE => WIN_TITLE_SCALE, LEN => MSG_GAME_OVER'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_GAME_OVER, lit => t_over);
    u_pwin : entity work.text_draw --PLAYER 1 WINS or PLAYER 2 WINS, same size
        generic map (X => WIN_PLAYER_X, Y => WIN_TEXT_Y, SCALE => WIN_TEXT_SCALE, LEN => MSG_PLAYER_1_WINS'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => win_msg, lit => t_pwin);
    u_you : entity work.text_draw
        generic map (X => WIN_HUMAN_X, Y => WIN_TEXT_Y, SCALE => WIN_TEXT_SCALE, LEN => MSG_YOU_WIN'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_YOU_WIN, lit => t_you);
    u_cpuw : entity work.text_draw
        generic map (X => WIN_CPU_X, Y => WIN_TEXT_Y, SCALE => WIN_TEXT_SCALE, LEN => MSG_CPU_WINS'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_CPU_WINS, lit => t_cpuw);
    u_final : entity work.text_draw
        generic map (X => WIN_LABEL_X, Y => WIN_LABEL_Y, SCALE => WIN_LABEL_SCALE, LEN => MSG_FINAL_SCORE'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_FINAL_SCORE, lit => t_final);
    u_wl : entity work.text_draw
        generic map (X => WIN_LEFT_SCORE_X, Y => WIN_SCORE_Y, SCALE => WIN_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => l_one, lit => t_wl);
    u_wc : entity work.text_draw
        generic map (X => WIN_COLON_X, Y => WIN_SCORE_Y, SCALE => WIN_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_COLON, lit => t_wc);
    u_wr : entity work.text_draw
        generic map (X => WIN_RIGHT_SCORE_X, Y => WIN_SCORE_Y, SCALE => WIN_SCORE_SCALE, LEN => 1)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => r_one, lit => t_wr);
    u_ret : entity work.text_draw
        generic map (X => WIN_MSG_X, Y => WIN_MSG_Y, SCALE => WIN_MSG_SCALE, LEN => MSG_RETURN_MENU'length)
        port map (clk => clk, hcount => hcount, vcount => vcount, msg => MSG_RETURN_MENU, lit => t_ret);

    -- Stage 2: one drawing color, so the layers just OR together.
    -- With more colors this becomes an if/elsif chain in the layer order (ball, paddles, walls and net).
    with ui.menu_sel select
        sel_box <= box_fill(0) when PRACTICE,
                   box_fill(1) when VS_COMPUTER,
                   box_fill(2) when TWO_PLAYER;

    menu_text <= t_menu or t_prac or t_cpu or t_two or t_start or t_hold;

    process (ui, t_pong, t_press, sel_box, menu_text, box_edge, top_wall, bot_wall, prac_wall, net,
             pad_l, pad_r, ball_on, t_2l, t_2c, t_2r, t_cur, t_curn, t_best, t_bestn, t_ply, t_plyn,
             t_cpul, t_cpun, t_over, t_pwin, t_you, t_cpuw, t_final, t_wl, t_wc, t_wr, t_ret)
    begin
        fg <= '0';
        case ui.screen is
            when WELCOME =>
                fg <= t_pong or t_press;

            when MENU =>
                if sel_box = '1' then --highlighted box is filled, its label cut out of it
                    fg <= not menu_text;
                else
                    fg <= menu_text or box_edge(0) or box_edge(1) or box_edge(2) or box_edge(3);
                end if;

            when GAME =>
                case ui.mode is
                    when PRACTICE =>
                        fg <= ball_on or pad_l or prac_wall or top_wall or bot_wall
                              or t_cur or t_curn or t_best or t_bestn;
                    when TWO_PLAYER =>
                        fg <= ball_on or pad_l or pad_r or net or top_wall or bot_wall
                              or t_2l or t_2c or t_2r;
                    when VS_COMPUTER =>
                        fg <= ball_on or pad_l or pad_r or net or top_wall or bot_wall
                              or t_ply or t_plyn or t_cpul or t_cpun;
                end case;

            when WINNER =>
                if ui.mode = VS_COMPUTER then --the human is always the left paddle
                    if ui.winner = '0' then
                        fg <= t_over or t_final or t_wl or t_wc or t_wr or t_ret or t_you;
                    else
                        fg <= t_over or t_final or t_wl or t_wc or t_wr or t_ret or t_cpuw;
                    end if;
                else
                    fg <= t_over or t_final or t_wl or t_wc or t_wr or t_ret or t_pwin;
                end if;
        end case;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            if blank_1 = '1' then --no color outside the 640 x 480 area
                red <= "00";
                green <= "00";
                blue <= "00";
            elsif fg = '1' then
                red <= FG_RED;
                green <= FG_GREEN;
                blue <= FG_BLUE;
            else
                red <= BG_RED;
                green <= BG_GREEN;
                blue <= BG_BLUE;
            end if;
            hsync_o <= hsync_1;
            vsync_o <= vsync_1;
        end if;
    end process;
end architecture;
