# rtl/pkg

Shared VHDL packages. They only hold names: types, records, constants and a few tables. No
signals and no logic. Every block declares its own registers and uses these constants for sizes
and start values, so changing a number is a one-line edit here.

| Package | Holds |
|---|---|
| `vga_config_pkg` | 640 x 480 timing numbers, clock rates |
| `game_types_pkg` | `screen_t` (WELCOME, MENU, GAME, WINNER), `game_mode_t`, `SCORE_BITS`, the records `ball_events_t` and `ui_state_t` |
| `game_config_pkg` | Field, walls, paddles, ball, fixed point, hit zones, speed and angle tables, serve, scoring, button masks and hold times, computer opponent numbers |
| `graphics_pkg` | 5 x 7 font (digits and letters) and every on-screen message |
| `screen_config_pkg` | Colors and where every piece of text and every menu box goes, at what scale |

Compile order: `game_types_pkg`, `vga_config_pkg`, `graphics_pkg`, `game_config_pkg`,
`screen_config_pkg`.

## Main values

| Item | Value |
|---|---|
| Score band | rows 0 to 29 |
| Walls | 2 px, rows 30 to 31 and 460 to 461; practice wall x 638 to 639 |
| Field | rows 32 to 459 |
| Paddles | 112 x 12, 16 px from the edge (faces at x 28 and 612), y 32 to 348, start 190, 8 px per frame |
| Ball | 8 x 8, serve from (316, 242), y 32 to 452 |
| Hit on a paddle | ball x snaps to 28 (left) or 604 (right); practice wall snap 630 |
| Out | left when x <= -8, right when x >= 640 |
| Fixed point | 4 fraction bits; x 11.4 signed, y 9.4, dx 5.4, dy 6.4 |
| Speed levels | 0 to 6, up one every 5 hits; dx 64, 96, 120, 136, 148, 156, 160 (raw, 1/16 px) |
| Hit zones | 8, starting at offsets 0, 15, 30, 45, 59, 74, 89, 104 |
| Bend | zone angle / 2; paddle nudge = vel x 2 raw (vel / 8 px); clamp to 45 degrees |
| Serve | 90 frame pause, first toward P1, dy 7 raw, up and down alternate |
| Holds | select 60 frames, exit (all 4) 60 frames |
| Match | first to 7; scores stop at 99 |
