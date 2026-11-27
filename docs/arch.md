# Architecture

How the design is split into blocks and how they talk. Why we made the big choices is in
[decisions.md](decisions.md).

## Rules

- One clock, 25.175 MHz, made by the MMCM from the 12 MHz board clock (decision 001).
- Game logic waits for MMCM `LOCKED`. Registers start from their start values. The reset button
  just sends the game FSM back to the menu (decision 002).
- Game state changes only on `frame_tick`, once per frame at the start of blanking. The renderer
  only reads (decision 003).

## Blocks

![Block diagram](img/block_diagram.png)

Buttons come in on the left, the picture goes out on the right. Game state means paddle y, ball x and y,
scores and the FSM state. To edit the diagram, open `img/block_diagram.drawio` in draw.io and export
it back to `block_diagram.png`.

| Block | Folder | Does |
|---|---|---|
| `clocking` | platform | MMCM, 12 MHz in, 25.175 MHz out, `locked` |
| `buttons` | platform | Sync and debounce all 6 buttons. Outputs `held(5:0)` and `pressed(5:0)` (one clock pulse per press) for every button. |
| `vga_timing` | video | `hcount`, `vcount`, syncs, `blank`, `frame_tick` |
| `game_fsm` | game | Menu, serve, play, game over. Owns mode, difficulty, scores, best rally. Decides what each ball event means. |
| `paddle` (x2) | game | Moves on `frame_tick` from up/down, ramps up while held, stops at the edges. Takes a `max_speed` input. |
| `cpu_player` | game | Makes fake up/down for the right paddle in vs computer mode. Aims at where the ball was a few frames ago. Easy and hard change the delay and the paddle `max_speed`. |
| `ball` | game | Position, velocity, speed steps, bounces, hit angle. Reports events only: `paddle_hit`, `wall_hit`, `out_left`, `out_right`. Knows nothing about modes except `right_is_wall` (practice). |
| `renderer` | video | One small draw block per object (paddles, ball, net, score digits, menu text, winner text), each saying "my pixel is on". A combiner picks by priority, ball on top. |
| `pong_top` | top | Wiring only. |

## Who decides what

- The right paddle takes P2 buttons in 2 player mode and `cpu_player` in vs computer mode. In
  practice mode it isn't used, the right side is a wall.
- `ball` says what happened, `game_fsm` says what it means. Ball out on the left is a point for P2
  in 2 player and vs computer, and the end of the streak in practice.
- The FSM uses `pressed` for start, reset and menu moves. The paddles use `held`.

## Pixel pipeline

Every draw block must output its pixel on the same clock as `blank` and the syncs, or objects shift
sideways. The score digits read a font ROM, and a block RAM read takes 1 clock, so their path is
1 clock longer. All other draw paths and `blank`, `hsync`, `vsync` get delayed to match. The exact
delay is set in the renderer design.

## Pins

VGA Pmod on JA (8 pins: 2 bits each of R, G, B, plus hsync and vsync). The 6 buttons go on other
pins, to be picked when we write the constraints.

## Not decided yet

- Ball speed format (how many fraction bits), angle table and speed steps: ball design doc, after
  the golden model.
- FSM states in detail: game_fsm design doc.
- Exact port lists and widths: interfaces.md.
- Resource estimate: after the block designs.
