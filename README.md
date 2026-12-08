# VGA Pong

Pong built from logic, not software. It runs on a Digilent Cmod A7 35T FPGA and draws to a VGA
monitor at 640 x 480, 60 Hz. There is no processor: every paddle move, bounce and score is plain
hardware written in VHDL.

Team: Jaimin Kadiwal, Farren Martinus

![Welcome, menu, game and winner screens](docs/img/screens/overview.png)

## Features

- Three modes: 2 player, vs computer, and 1 player practice against a wall.
- First to 7 wins. Practice keeps your current hit streak and your best streak.
- Where the ball lands on the paddle sets its angle, and a moving paddle bends it further.
- The ball speeds up every 5th paddle hit, up to 10 px per frame.
- A computer player that looks at the ball every 9 frames and moves at 5 px per frame (you move at 8),
  so it can be beaten.
- Text, digits and menus drawn from a built-in font. No frame buffer and no block RAM.

![Practice and vs computer](docs/img/screens/modes.png)

## Controls

Four push buttons: P1 up, P1 down, P2 up, P2 down. The menu is a 2 x 2 grid laid out like the buttons.

| Button | In the menu (hold 1 s) | In a game |
|---|---|---|
| P1 up | PRACTICE | left paddle up |
| P1 down | VS COMPUTER | left paddle down |
| P2 up | 2 PLAYER | right paddle up (2 player) |
| P2 down | START the picked mode | right paddle down (2 player) |

- At power-up a welcome screen shows. Press any button to get to the menu.
- Hold all four buttons for 1 s during a game or on the winner screen to go back to the menu.
- A hold counts once per press, so a bouncy button can't trigger twice.

## How it works

Every block runs on one 25.175 MHz pixel clock. The game updates once per frame: at line 480, when
the screen goes blank, `vga_timing` fires `frame_tick`. The paddles move, then the ball moves and
checks for hits, then the game FSM scores and picks the next screen. That chain takes about 5 clocks
out of the 36,000 in blanking, so the picture never shows a half-updated game. While the screen is
drawn, the renderer only reads the game state and picks a color for each pixel.

![System diagram](docs/img/system.png)

![Flow diagram](docs/img/flow.png)

The design notes for each block are in [docs/](docs/README.md).

## Size

Synthesis for the `xc7a35tcpg236-1`: about 1,840 LUTs (9%), 890 flip-flops, 0 block RAM, 0 DSP.
Timing met with 22.6 ns of slack on the 39.7 ns pixel clock.

## Layout

| Folder | Holds |
|---|---|
| `docs/` | spec, architecture, interfaces, per-block designs, decisions, status, diagrams |
| `rtl/pkg/` | shared constants, types, font and screen layout |
| `rtl/platform/` | pixel clock, button input |
| `rtl/video/` | VGA timing, renderer, text drawing |
| `rtl/game/` | game FSM, ball, paddles, computer player |
| `rtl/top/` | top-level wiring only |
| `constr/` | pin and timing constraints |
| `scripts/` | build script |

## Build

You need Vivado (we use 2026.1) and a constraints file in `constr/` with the pins for your buttons
and VGA Pmod.

```
vivado -mode batch -source scripts/build.tcl -tclargs <project folder>
```

Use a project folder outside the repo. The bitstream ends up in
`<project folder>/pong.runs/impl_1/pong_top.bit`.

## Keep it on the board (flash)

A bitstream loaded over USB is gone when the power goes off. To have the game start on power-up,
write it to the board's SPI flash.

1. In the constraints file, set the configuration properties `CFGBVS VCCO`, `CONFIG_VOLTAGE 3.3`,
   `SPI_BUSWIDTH 4`, `CONFIGRATE 33` and `COMPRESS TRUE`. Then build.
2. In the Vivado Tcl console, turn the bitstream into a flash file:
   ```
   write_cfgmem -format mcs -size 4 -interface SPIx4 -loadbit {up 0x00000000 pong_top.bit} -file pong.mcs -force
   ```
3. In Hardware Manager, right-click the FPGA, choose Add Configuration Memory Device, pick
   `n25q32-3.3v-spi-x1_x2_x4`, and program it with `pong.mcs`.
4. Unplug the board and plug it back in. The game starts on its own.

## Design rules we kept

- Anything that crosses between blocks is written in `docs/interfaces.md` first.
- The renderer only reads game state, it never changes it.
- Game state updates once per frame tick.
- `main` always builds.
- The Vivado project is never committed. Rebuild it with `scripts/build.tcl`.
