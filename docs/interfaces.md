# Interfaces

Every block's ports: name, width, and what the signal means in time. If two blocks disagree with this
file, this file wins.

## Conventions

- Everything runs on `clk` (25.175 MHz). All outputs are registered.
- **Pulse**: high for exactly one clock. **Level**: held until changed.
- Positions are the **top-left** pixel of the object. x is `unsigned(9 downto 0)` (0 to 639), y is
  `unsigned(8 downto 0)` (0 to 479). Watch for overflow when adding a size to y near the bottom.
- Inside the game blocks ports use `unsigned`, `std_logic` and records from `pong_pkg`. Only
  `pong_top` ports, which go to real pins, are plain `std_logic` and `std_logic_vector`.
- Fractions stay inside the ball. Every port carries whole pixels.

## Frame update chain

Once per frame, during blanking:

```
frame_tick ─▶ cpu_player, paddle L, paddle R ─▶ paddle_done ─▶ ball ─▶ ball_done ─▶ game_fsm
```

- Every block in the chain always raises its `done`, even when frozen. A frozen block just doesn't
  move. The chain never stops.
- `cpu_player` uses the ball position from the previous frame. That lag is on purpose.
- The two paddles take the same number of clocks, so the ball starts on their shared `paddle_done`.
- Everything in the chain finishes long before line 0 (36,000 clocks available, see decision 003).

## Button bit order

| Bit | Button |
|---|---|
| 0 | P1 up |
| 1 | P1 down |
| 2 | P2 up |
| 3 | P2 down |
| 4 | start |
| 5 | reset |

## Blocks

### clocking

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `clk_12` | in | std_logic | 12 MHz board clock |
| `clk` | out | std_logic | 25.175 MHz pixel clock |
| `locked` | out | std_logic | Level. 1 when `clk` is stable. |

### buttons

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `btn_n` | in | std_logic_vector(5 downto 0) | Raw buttons, active low (pressed = 0), bit order above |
| `held` | out | std_logic_vector(5 downto 0) | Level. 1 while the debounced button is pressed. |
| `pressed` | out | std_logic_vector(5 downto 0) | Pulse on each new press |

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
| `up`, `down` | in | std_logic | Level, from `held` or `cpu_player` |
| `max_speed` | in | unsigned | Level. Speed cap in px per frame. |
| `y` | out | unsigned(8 downto 0) | Top of the paddle |
| `vel` | out | signed | Speed this frame, px per frame, + is down. The ball uses it for the nudge. |
| `done` | out | std_logic | Pulse when `y` and `vel` are updated |

### cpu_player

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `start` | in | std_logic | Pulse, `frame_tick` |
| `level` | in | std_logic | Level. 0 = easy, 1 = hard. |
| `ball_x`, `ball_y` | in | unsigned | Ball position from last frame |
| `paddle_y` | in | unsigned(8 downto 0) | Right paddle position |
| `up`, `down` | out | std_logic | Level, held for the frame |

In `pong_top`, paddle R takes `up`/`down` from P2 `held` in 2 player mode and from `cpu_player` in
vs computer mode. `max_speed` comes from the mode and level too.

### ball

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `start` | in | std_logic | Pulse, `paddle_done` |
| `freeze` | in | std_logic | Level. 1 = stay still. |
| `serve` | in | std_logic | Pulse. Latched, applied on the next update: ball to center, start speed. |
| `serve_dir` | in | std_logic | Level. 0 = toward left, 1 = toward right. |
| `right_is_wall` | in | std_logic | Level. 1 in practice mode. |
| `paddle_l_y`, `paddle_r_y` | in | unsigned(8 downto 0) | This frame's paddle positions |
| `paddle_l_vel`, `paddle_r_vel` | in | signed | This frame's paddle speeds |
| `x` | out | unsigned(9 downto 0) | Whole pixel only |
| `y` | out | unsigned(8 downto 0) | Whole pixel only |
| `events` | out | `ball_events_t` | Valid only on the clock `done` is high |
| `done` | out | std_logic | Pulse when the update is finished |

### game_fsm

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `locked` | in | std_logic | Stay in start state until 1 |
| `start` | in | std_logic | Pulse, `ball_done` |
| `events` | in | `ball_events_t` | Read on `start` |
| `pressed` | in | std_logic_vector(5 downto 0) | From `buttons` |
| `freeze` | out | std_logic | Level, to paddles and ball |
| `serve`, `serve_dir` | out | std_logic | See ball |
| `right_is_wall` | out | std_logic | Level |
| `mode` | out | `mode_t` | Level |
| `cpu_level` | out | std_logic | Level |
| `ui` | out | `ui_state_t` | Level. Everything the renderer needs from the FSM. |

### renderer

| Port | Dir | Type | Meaning |
|---|---|---|---|
| `hcount`, `vcount`, `hsync`, `vsync`, `blank` | in | | From `vga_timing` |
| `state` | in | `game_state_t` | Positions plus `ui` |
| `red`, `green`, `blue` | out | std_logic_vector(1 downto 0) | To the VGA Pmod |
| `hsync_o`, `vsync_o` | out | std_logic | Syncs delayed to match the pixel pipeline |

## Records in pong_pkg

| Record | Field | Type | Meaning |
|---|---|---|---|
| `ball_events_t` | `paddle_hit` | std_logic | Ball bounced off a paddle |
| | `wall_hit` | std_logic | Ball bounced off top, bottom, or the practice wall |
| | `out_left` | std_logic | Ball fully past the left edge |
| | `out_right` | std_logic | Ball fully past the right edge |
| `ui_state_t` | `screen` | `screen_t` | MENU, GAME or WINNER |
| | `menu_sel` | unsigned(1 downto 0) | Highlighted menu row |
| | `score_l`, `score_r` | unsigned(6 downto 0) | 0 to 99. In practice: current streak and best. |
| | `winner` | std_logic | 0 = left, 1 = right |
| `game_state_t` | `paddle_l_y`, `paddle_r_y` | unsigned(8 downto 0) | |
| | `ball_x` | unsigned(9 downto 0) | |
| | `ball_y` | unsigned(8 downto 0) | |
| | `ui` | `ui_state_t` | |

| Type | Values |
|---|---|
| `screen_t` | MENU, GAME, WINNER |
| `mode_t` | TWO_PLAYER, PRACTICE, VS_CPU |

## Open

- Widths of `max_speed` and `vel`: set once the paddle speeds are tuned in the golden model.
- What a practice streak above 99 shows (cap at 99, or wrap).
