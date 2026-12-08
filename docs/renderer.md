# Renderer

The renderer decides the color of one pixel every clock. It never stores the picture: the beam
sweeps the screen one pixel per clock, and for each pixel the renderer works out what is there
right now, from the paddles, the ball and `ui`. Files: `rtl/video/renderer.vhd` and
`rtl/video/text_draw.vhd`.

All sizes, positions, colors, the font and every message come from the packages
(`game_config_pkg`, `screen_config_pkg`, `graphics_pkg`). The renderer has no numbers of its own.

## Screens

| `ui.screen` | What is drawn |
|---|---|
| WELCOME | PONG, PRESS ANY BUTTON |
| MENU | MENU, a 2 x 2 grid of boxes in the same layout as the controllers (PRACTICE, TWO PLAYER / VS COMPUTER, START), HOLD ONE BUTTON. The box of `ui.menu_sel` is filled and its label is cut out of it. |
| GAME | Score band on top, then the field between two 2 px walls. 2 player: both paddles, dashed net, `3 : 5`. Practice: left paddle, wall on the right, `CURRENT 12` and `BEST 24`. Vs computer: both paddles, net, `PLAYER 3` and `CPU 5`. |
| WINNER | GAME OVER, the winner line (PLAYER 1 WINS, PLAYER 2 WINS, YOU WIN or CPU WINS), FINAL SCORE, the score, HOLD ALL 4 FOR MENU |

Colors: black background, everything else white (`BG_*` and `FG_*` in `screen_config_pkg`).

## Drawing text without dividing

Each letter is a 5 x 7 font bitmap. A letter takes 6 columns (5 dots and a 1 column gap), and
every dot is blown up into a square of `SCALE` x `SCALE` screen pixels.

The obvious way is to divide: font column = (hcount - X) / SCALE, letter = column / 6. But
dividing by 3 or 6 builds a real divider, one per line of text. The beam never jumps, though: it
moves one pixel to the right every clock and one row down every line. So `text_draw` counts
instead, like an odometer:

| Counter | Range | Steps when |
|---|---|---|
| `sub` | 0 to SCALE - 1 | every clock |
| `col` | 0 to 5 (5 = gap) | `sub` wraps |
| `letter` | 0 to LEN - 1 | `col` wraps |
| `vsub` | 0 to SCALE - 1 | once per line, at hcount = X |
| `row` | 0 to 6 | `vsub` wraps |

All of them restart when the beam reaches the text's left edge (and the rows when it reaches the
top edge). The pixel is lit when it is inside the text's rectangle, `col` is not the gap, and the
font bit is 1. Bit 4 of a font row is the leftmost dot.

Every line of text has its own `text_draw`, 28 in total. Only one screen shows at a time, so
they could share counters, but at about 20 flip-flops each the whole set is a small part of the
chip, and one block per line keeps the code simple.

Score digits use the same block. The renderer turns each score into font letters (tens digit by
compares, no divider) and passes them in as a 1 or 2 letter message.

## Layers

Order, top first: ball, paddles, walls and net, background. The score band sits above the top
wall, and paddles stay inside the field, so the only overlaps left are the ball over the net and
the ball over a paddle corner after a miss. Everything is drawn in one color, so the layers are
simply ORed. If objects ever get different colors, this becomes an if/elsif chain in the same
order.

## Timing

Two stages, so the color comes out 2 clocks after the beam position went in:

| Stage | Work | Registered |
|---|---|---|
| 1 | Shape compares (walls, net, paddles, ball, menu boxes); text counters and font bit | One bit per object |
| 2 | Pick the screen's objects, OR them; `blank` forces black | `red`, `green`, `blue` |

`hcount`, `vcount`, `hsync`, `vsync` and `blank` leave `vga_timing` on the same clock, so the
renderer delays `hsync`, `vsync` and `blank` by the same 2 clocks. Checked in simulation: the
ball's left edge lands on exactly `ball_x`, and the delayed syncs match the color on every pixel.

The ball's x is signed, so a ball that has gone past an edge is drawn only for the part still on
screen.
