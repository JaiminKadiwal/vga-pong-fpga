# Architecture

How the design is split into blocks and how they talk. Why we made the big choices is in
[decisions.md](decisions.md).

## Rules

- One clock, 25.175 MHz, made by the MMCM from the 12 MHz board clock (decision 001).
- Game logic waits for MMCM `LOCKED`. Registers start from their start values. There is no reset
  button: holding all four buttons for about 1 s just sends the game FSM back to the menu
  (decisions 002, 009, 011).
- One update starts at `frame_tick`, at the start of blanking, and runs paddles, then ball, then
  FSM. All changes to game state finish inside that blanking interval. The renderer only reads
  (decisions 003, 007).

## Blocks

![Block diagram](img/block_diagram.png)

Buttons come in on the left, the picture goes out on the right. Game state means paddle y, ball x and y,
and the FSM's `ui` record, bundled into one record in `pong_top`. The exact wiring is in
[interfaces.md](interfaces.md); the diagram is the overview. To edit the diagram, open `img/block_diagram.drawio` in draw.io and export
it back to `block_diagram.png`.

| Block | Folder | Does |
|---|---|---|
| `clocking` | platform | MMCM, 12 MHz in, 25.175 MHz out, `locked` |
| `buttons` | platform | Invert, sync and debounce the 4 buttons. Outputs `held(3:0)`, 1 while each button is pressed. |
| `vga_timing` | video | `hcount`, `vcount`, syncs, `blank`, `frame_tick` |
| `game_fsm` | game | Menu, serve, play, game over. Owns mode, scores, best rally. Times button holds and the serve pause with two frame counters (decision 018). Owns every serve rule. Decides what each ball event means. |
| `paddle` (x2) | game | Moves on `frame_tick` from up/down at a constant speed, stops at the edges. Takes a `max_speed` input. |
| `cpu_player` | game | Makes fake up/down for the right paddle in vs computer mode. Aims at where the ball was a few frames ago. One difficulty: the delay and the paddle `max_speed` are fixed. |
| `ball` | game | Position, velocity, speed steps, bounces, hit angle. Reports events only: `paddle_hit`, `wall_hit`, `out_left`, `out_right`. Knows nothing about modes except `right_is_wall` (practice). |
| `renderer` | video | One small draw block per object (paddles, ball, net, score digits, menu text, winner text), each saying "my pixel is on". A combiner picks by priority, ball on top. |
| `pong_top` | top | Wiring only. |

## Who decides what

- The right paddle takes P2 buttons in 2 player mode and `cpu_player` in vs computer mode. In
  practice mode it isn't used, the right side is a wall.
- `ball` says what happened, `game_fsm` says what it means. Ball out on the left is a point for P2
  in 2 player and vs computer, and the end of the streak in practice.
- The FSM and the paddles both use `held`. The paddles move on every frame a button is held. The FSM
  only acts when a button pattern stays held for about 1 s (decision 011).
- The FSM freezes paddles and ball separately. During the serve pause only the ball is frozen.

## Pixel pipeline

Every draw block must output its pixel on the same clock as `blank` and the syncs, or objects shift
sideways. The score digits read a font ROM, and a block RAM read takes 1 clock, so their path is
1 clock longer. All other draw paths and `blank`, `hsync`, `vsync` get delayed to match. The exact
delay is set in the renderer design.

## Pins

VGA Pmod on JA (8 pins: 2 bits each of R, G, B, plus hsync and vsync). The 4 external buttons go on
other pins, active low with internal pull-ups, to be picked when we write the constraints. The
board's own two buttons are not used.

## Not decided yet

- Computer player speed cap and reaction delay.
- Screen layout, digit size and pixel pipeline delay: renderer design doc.
- Resource estimate: after the block designs.

Decided in their own docs: ball sizes, number format, bounces, angle table and speed steps in
[ball.md](ball.md); paddle speed in decision 014; hit angle rule in decision 015; FSM states, arrows and the serve in
[game_fsm.md](game_fsm.md) and decision 016.
