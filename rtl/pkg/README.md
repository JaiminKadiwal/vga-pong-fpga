# rtl/pkg

Shared VHDL package (`pong_pkg.vhd`). One source of truth: both of us agree on changes here before
they go in.

The package only holds names: types, records, constants, and maybe small helper functions. It has
no signals. Each block declares its own registers and uses these constants for their sizes and start
values (for example `signal y : unsigned(8 downto 0) := PADDLE_START_Y;`). A start value only loads
at power-up, so the `serve` and `recenter` logic still resets things for each new match.

## Checklist: everything that goes in

Constant names are up to whoever writes the package. Values come from the file in the last column.
Positions are the top-left pixel of the object.

### Screen and walls

| Item | Value | From |
|---|---|---|
| Visible area | 640 x 480 | spec REQ-VID-01 |
| Top and bottom wall lines | 1 px thick, at y = 0 and y = 479 | ball.md Sizes |
| Practice wall line | 1 px, at x = 639 | ball.md Practice wall |

### Paddles

| Item | Value | From |
|---|---|---|
| Height x width | 112 x 12 | ball.md Sizes |
| Left paddle x | 16 (face at 28) | ball.md Sizes |
| Right paddle x | 612 (face at 611) | ball.md Sizes |
| Start y (center) | 184 | ball.md Sizes |
| y range | 0 to 368 (480 - 112) | ball.md Sizes |
| Speed while held | 8 px/frame, constant | decision 014 |
| `max_speed` for players | 8 | decision 014 |
| `max_speed` for the computer | TBD | decision 012 |
| Computer extra reaction delay | TBD frames | decision 012 |

### Ball

| Item | Value | From |
|---|---|---|
| Size | 8 x 8 | ball.md Sizes |
| Serve position | x = 316, y = 236 | ball.md Sizes |
| y range | 1 to 471 | ball.md Sizes |
| Snap x on a paddle hit | 28 (left), 604 (right) | ball.md Paddles |
| Snap x on the practice wall | 631 | ball.md Practice wall |
| Out | left when x <= -8, right when x > 639 | ball.md Out |
| Fraction bits | 4 | ball.md Fixed point |
| Widths (with fraction) | x signed 15, y unsigned 13, dx signed 9, dy signed 10 | ball.md Fixed point |
| Hits per speed level | 5 | ball.md Speed steps |
| Levels | 0 to 6 | ball.md Speed steps |
| dx per level (raw, 1/16 px) | 64, 96, 120, 136, 148, 156, 160 | ball.md Speed steps |
| Zone dy table (raw, 7 levels x 4 angles, up to 45 deg) | the table in ball.md (last column = dx) | ball.md Speed steps |
| Hit rule | dy_in + zone_dy / 2 + nudge, clamp to +- dx | ball.md Hit angle, decision 015 |
| Paddle nudge | vel / 8 px, raw `dy` + (`vel` shifted left by 1) | ball.md Nudge |
| Zone starts (hit offset) | 0, 15, 30, 45, 59, 74, 89, 104 (offset runs 0 to 118) | ball.md Hit angle |

### Game

| Item | Value | From |
|---|---|---|
| Hold time for menu and exit | 60 frames (`HOLD_FRAMES`) | decision 011 |
| Points to win | 7 | spec REQ-MOD-01, REQ-MOD-07 |
| Score display limit | 99 | spec REQ-MOD-03 |
| Serve pause | 90 frames | decision 016 |
| First serve direction | toward P1 (`serve_dir` = 0) | decision 016 |
| Serve dy (raw, 1/16 px) | 7, sign from `serve_up` | decision 016 |

### Types and records

All in [docs/interfaces.md](../../docs/interfaces.md), section "Records in pong_pkg":
`screen_t`, `mode_t`, `ball_events_t`, `ui_state_t`, `game_state_t`.

### Port widths

| Signal | Type | From |
|---|---|---|
| Paddle y, ball y (ports) | unsigned(8 downto 0) | interfaces.md Conventions |
| Ball x (port) | signed(10 downto 0) | interfaces.md Conventions |
| `max_speed` | unsigned(3 downto 0) | decision 014 |
| `vel` | signed(4 downto 0) | decision 014 |
| Scores | unsigned(6 downto 0) | interfaces.md Records |
| Buttons `held` | std_logic_vector(3 downto 0), bit 0 = P1 up, 1 = P1 down, 2 = P2 up, 3 = P2 down | interfaces.md |

The serve rows were decided on 2026-12-06. `pong_pkg.vhd` already holds provisional names for what
`game_fsm`, `paddle` and `ball` use (marked in its header). Renaming is fine, but the same names change in those three blocks too. The TBD rows can go in with a placeholder value now. Changing them later is a one-line edit here.
