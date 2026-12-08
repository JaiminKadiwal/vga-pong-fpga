# Interfaces

Every block's ports: name, width, and what the signal means in time. If two blocks disagree with this
file, this file wins.

## Conventions

- Everything runs on `clk` (25.175 MHz). All outputs are registered.
- **Pulse**: high for exactly one clock. **Level**: held until changed.
- Positions are the **top-left** pixel of the object. Paddle y is `unsigned(8 downto 0)` (0 to 479).
  Ball x is `signed(10 downto 0)` because the ball can leave the screen to score (-1024 to 1023).
  Ball y is `unsigned(8 downto 0)`, the ball never leaves at the top or bottom.
- **Widen before you add.** Add sizes and speeds at a width that can't wrap, then compare. A 9 bit
  y of 400 plus the 112 px paddle height is 512, which wraps to 0.
- Inside the game blocks ports use `unsigned`, `signed`, `std_logic` and records from `game_types_pkg`.
  Only `pong_top` ports, which go to real pins, are plain `std_logic` and `std_logic_vector`.
- Fractions stay inside the ball. Every port carries whole pixels.
- Clock ports (`clk`) are on every block and left out of the tables below.

## Frame update chain

One update starts at `frame_tick`. Every change to published state finishes inside that same
blanking interval.

```
frame_tick ─▶ cpu_player, paddle L, paddle R ─▶ paddle_done ─▶ ball ─▶ ball_done ─▶ game_fsm
```

- Every block in the chain always raises its `done`, even when frozen. A frozen block just doesn't
  move. The chain never stops.
- Both paddles finish a fixed number of clocks after `start`, the same for both. `paddle_done` is
  paddle L's `done`. The testbench checks that paddle R's `done` comes on the same clock.
- `cpu_player` and the paddles start on the same pulse, so the paddle uses the CPU's command from
  the previous frame. With the CPU looking at last frame's ball, its reaction is 2 frames behind,
  plus its fixed extra delay (decision 012). The CPU's first command after power-up is neither up nor
  down.
- Budget: the whole chain must finish within 36,000 clocks (decision 003). Each block should stay
  under 1,000.

## Button bit order and wiring

All four buttons are external, active low, with the FPGA's internal pull-up on each pin (pressed = 0).
The board's own two buttons are not used.

| Bit | Button | Menu cell (decision 011) |
|---|---|---|
| 0 | P1 up | PRACTICE, top left |
| 1 | P1 down | VS COMPUTER, bottom left |
| 2 | P2 up | 2 PLAYER, top right |
| 3 | P2 down | START, bottom right |

## Blocks

### clocking

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `clk_12` | in | std_logic | 12 MHz board clock |
| `clk` | out | std_logic | 25.175 MHz pixel clock |
| `locked` | out | std_logic | Level. 1 when `clk` is stable. Already synchronized to `clk` (2 flip-flops after the MMCM's `LOCKED`). |

### buttons

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `btn_i` | in | std_logic_vector(3 downto 0) | Raw buttons, active low, bit order above |
| `held_o` | out | std_logic_vector(3 downto 0) | Level. 1 while the debounced button is pressed. |

Inside: invert to active high, synchronize (3 flip-flops), then debounce (`WIDTH` 20, about 42 ms).
In `pong_top` the output is the signal `held`.

### vga_timing

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `hcount` | out | unsigned(9 downto 0) | 0 to 799 |
| `vcount` | out | unsigned(9 downto 0) | 0 to 524 |
| `hsync`, `vsync` | out | std_logic | Active low |
| `blank` | out | std_logic | 1 outside 640 x 480 |
| `frame_tick` | out | std_logic | Pulse at the start of line 480 |

`hcount`, `vcount`, `hsync`, `vsync` and `blank` all describe the same pixel on the same clock.

### paddle (x2)

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `start` | in | std_logic | Pulse, `frame_tick` |
| `freeze` | in | std_logic | Level. 1 = don't move. |
| `recenter` | in | std_logic | Pulse. Latched until the next update, which puts the paddle at the vertical center. Wins over `freeze`. |
| `up`, `down` | in | std_logic | Level, from `held` or `cpu_player`. Both 1 = stop. |
| `max_speed` | in | unsigned(3 downto 0) | Level. Speed cap in px per frame, 1 to 8. The paddle moves `min(8, max_speed)`. 8 for players. |
| `y` | out | unsigned(8 downto 0) | Top of the paddle |
| `vel` | out | signed(4 downto 0) | How far the paddle actually moved this frame, after stopping at the edge. + is down. 0 when frozen or stopped at an edge. The ball uses it for the nudge. |
| `done` | out | std_logic | Pulse when `y` and `vel` are updated |

### cpu_player

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `start` | in | std_logic | Pulse, `frame_tick` |
| `enable` | in | std_logic | Level. 1 in vs computer mode. 0 = no presses, target back to the middle |
| `ball_y` | in | unsigned(8 downto 0) | Ball position from last frame |
| `going_right` | in | std_logic | From ball. 1 = ball heading toward the computer |
| `paddle_y` | in | unsigned(8 downto 0) | Right paddle position |
| `up`, `down` | out | std_logic | Level, held for the frame |

How it plays:
- Every `CPU_REACTION_FRAMES` (9) frames it picks a target for its paddle's center: the ball's
  center if the ball is coming toward it, the middle of the field (y 246) if the ball is going away.
- Every frame it presses down if its center is more than `CPU_DEAD_ZONE` (8) px above the target,
  up if more than 8 px below, nothing in between.
- Its paddle moves at `CPU_PADDLE_SPEED` (5) px per frame instead of 8, so steep fast balls get past.

In `pong_top`, paddle R takes `up`/`down` from P2 `held` in 2 player mode and from `cpu_player` in
vs computer mode. `max_speed` comes from the mode too.

### ball

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `start` | in | std_logic | Pulse, `paddle_done` |
| `freeze` | in | std_logic | Level. 1 = stay still. |
| `serve` | in | std_logic | Pulse. Latched until the next update, which recenters the ball at start speed and hit count 0. Serve wins over `freeze`. |
| `serve_dir` | in | std_logic | Level. 0 = toward left, 1 = toward right. |
| `serve_up` | in | std_logic | Level. 1 = serve with dy = -7 raw (up), 0 = dy = +7 (down). Read on a serve update. |
| `right_is_wall` | in | std_logic | Level. 1 in practice mode. |
| `paddle_l_y`, `paddle_r_y` | in | unsigned(8 downto 0) | This frame's paddle positions |
| `paddle_l_vel`, `paddle_r_vel` | in | signed(4 downto 0) | This frame's paddle movement |
| `x` | out | signed(10 downto 0) | Whole pixel only |
| `y` | out | unsigned(8 downto 0) | Whole pixel only |
| `going_right` | out | std_logic | 1 = dx > 0. For `cpu_player` |
| `events` | out | `ball_events_t` | Valid only on the clock `done` is high |
| `done` | out | std_logic | Pulse when the update is finished |

Event rules:
- Every update produces a fresh set of events. Nothing carries over from the last frame.
- A frozen update or a serve update produces no events.
- `out_left` and `out_right` are never both 1. Once the ball is out, it raises the out event once,
  then waits for `serve`.

### game_fsm

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `locked` | in | std_logic | From `clocking`, already synchronized. While 0, hold MENU and both freezes. |
| `start` | in | std_logic | Pulse, `ball_done` |
| `events` | in | `ball_events_t` | Read on `start` |
| `held` | in | std_logic_vector(3 downto 0) | Level, from `buttons`. Read on `start`. |
| `freeze_paddles` | out | std_logic | Level, to both paddles |
| `recenter` | out | std_logic | Pulse, to both paddles, at the start of every match |
| `freeze_ball` | out | std_logic | Level, to the ball |
| `serve`, `serve_dir`, `serve_up` | out | std_logic | See ball |
| `right_is_wall` | out | std_logic | Level |
| `mode` | out | `game_mode_t` | Level |
| `ui` | out | `ui_state_t` | Level. Everything the renderer needs from the FSM. |

Button holds (decision 011):
- The FSM reads `held` once per update. A hold counts when the same pattern stays held for
  `SELECT_HOLD_FRAMES` updates in a row (60, about 1 s; exit uses `EXIT_HOLD_FRAMES`, also 60). If the pattern changes, the count starts over.
- On WELCOME any press goes to MENU, no hold needed.
- In MENU only a pattern with exactly one button acts. In GAME and WINNER only all four acts
  (decision 017).
  Every other pattern does nothing.
- After any action, nothing acts again until `held` is all zeros. Entering WINNER counts as an
  action too: players may already be holding all four to exit when the last point is scored, and
  without this the winner screen would be dismissed a moment later.
- No press can be missed: a debounced press lasts at least 42 ms, longer than one frame (16.7 ms),
  and a hold is 60 frames anyway. The paddles read `held` the same way, every frame.

Freezes: during the serve pause `freeze_ball` = 1 and `freeze_paddles` = 0, so players can line up.

### renderer

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `hcount`, `vcount`, `hsync`, `vsync`, `blank` | in | | From `vga_timing` |
| `ui` | in | `ui_state_t` | Screen, menu choice, mode, scores, winner |
| `paddle_l_y`, `paddle_r_y` | in | unsigned(8 downto 0) | Paddle tops |
| `ball_x` | in | signed(10 downto 0) | Ball left edge |
| `ball_y` | in | unsigned(8 downto 0) | Ball top |
| `red`, `green`, `blue` | out | std_logic_vector(1 downto 0) | To the VGA Pmod |
| `hsync_o`, `vsync_o` | out | std_logic | Syncs delayed to match the pixel pipeline |

The ball can be partly off screen when it scores. The renderer only draws pixels inside 640 x 480.

## Records in game_types_pkg

| Record | Field | Type | Meaning |
|---|---|---|---|
| `ball_events_t` | `paddle_hit` | std_logic | Ball bounced off a paddle |
| | `wall_hit` | std_logic | Ball bounced off top, bottom, or the practice wall. Not used by the FSM yet. |
| | `out_left` | std_logic | Ball fully past the left edge |
| | `out_right` | std_logic | Ball fully past the right edge |
| `ui_state_t` | `screen` | `screen_t` | WELCOME, MENU, GAME or WINNER |
| | `menu_sel` | `game_mode_t` | Highlighted mode on the menu. TWO_PLAYER at power-up. |
| | `mode` | `game_mode_t` | So the renderer can draw the practice wall and streak labels |
| | `score_l`, `score_r` | unsigned(6 downto 0) | 0 to 99, stop at 99. In practice: current streak and best. |
| | `winner` | std_logic | 0 = left, 1 = right |

| Type | Values |
|---|---|
| `screen_t` | WELCOME, MENU, GAME, WINNER |
| `game_mode_t` | PRACTICE, TWO_PLAYER, VS_COMPUTER |

The speed-step hit count lives inside the ball, separate from the displayed scores, so stopping the
display at 99 never stops the speed steps.

Collision rules, fixed-point format, angle and speed tables are in [ball.md](ball.md). The packages and their main
values are in [rtl/pkg/README.md](../rtl/pkg/README.md).
