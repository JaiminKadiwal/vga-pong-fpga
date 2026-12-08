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

Buttons come in on the left, the picture goes out on the right. Game state means paddle y, ball x and y,
and the FSM's `ui` record, bundled into one record in `pong_top`. The exact wiring is in
[interfaces.md](interfaces.md); the diagram below is the overview.

![System diagram](img/system.png)

How one frame, one match and one rally run:

![Flow diagram](img/flow.png)

| Block | Folder | Does |
|---|---|---|
| `clocking` | platform | MMCM, 12 MHz in, 25.175 MHz out, `locked` |
| `buttons` | platform | Invert, sync and debounce the 4 buttons. Outputs `held(3:0)`, 1 while each button is pressed. |
| `vga_timing` | video | `hcount`, `vcount`, syncs, `blank`, `frame_tick` |
| `game_fsm` | game | Menu, serve, play, game over. Owns mode, scores, best rally. Times button holds and the serve pause with two frame counters (decision 018). Owns every serve rule. Decides what each ball event means. |
| `paddle` (x2) | game | Moves on `frame_tick` from up/down at a constant speed, stops at the edges. Takes a `max_speed` input. |
| `cpu_player` | game | Makes fake up/down for the right paddle in vs computer mode. Every 9 frames it picks a target: the ball if it is coming, the middle if it is going away. Its paddle is capped at 5 px per frame. One difficulty. |
| `ball` | game | Position, velocity, speed steps, bounces, hit angle. Reports events only: `paddle_hit`, `wall_hit`, `out_left`, `out_right`. Knows nothing about modes except `right_is_wall` (practice). |
| `renderer` | video | One small draw block per object (walls, paddles, ball, net, menu boxes, text and digits through `text_draw`), each saying "my pixel is on". A combiner picks the color. Design in [renderer.md](renderer.md). |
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
sideways. The renderer takes 2 clocks per pixel, so it delays `blank`, `hsync` and `vsync` by the same
2 clocks ([renderer.md](renderer.md)).

## Pins

VGA Pmod on JA (8 pins: 2 bits each of R, G, B, plus hsync and vsync). The 4 external buttons go on
other pins, active low with internal pull-ups. Both are set in `constr/cmod_a7_pong.xdc`. The
board's own two buttons are not used.

## Where each design lives

Ball sizes, number format, bounces, angle table and speed steps in [ball.md](ball.md); paddle speed in
decision 014; hit angle rule in decision 015; FSM states, arrows and the serve in [game_fsm.md](game_fsm.md)
and decision 016; screen layout and text in [renderer.md](renderer.md); computer player numbers in
[interfaces.md](interfaces.md).
