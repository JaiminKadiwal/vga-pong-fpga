# VGA Pong

Pong on the Digilent Cmod A7 35T, shown on a VGA monitor at 640 x 480, 60 Hz.
Three modes: 2 player, vs computer, and 1 player practice against a wall.
Written in VHDL with Vivado 2026.1.

Team: Jaimin Kadiwal, Farren Martinus

## Layout

| Folder | Holds |
|---|---|
| `docs/` | spec, architecture, interfaces, verification plan, decisions, bring-up log |
| `rtl/pkg/` | shared constants and types |
| `rtl/platform/` | pixel clock, button input |
| `rtl/video/` | VGA timing, renderer, font ROM |
| `rtl/game/` | game FSM, physics, paddles, computer player |
| `rtl/top/` | top-level wiring only |
| `tb/unit/` | one testbench per block, mirrors `rtl/` |
| `tb/system/` | full-game testbench with frame dumps |
| `constr/` | pin and timing constraints |
| `scripts/` | build, simulate, program flash |
| `tools/playtest/` | browser playtest of the game rules: open the .html in Chrome, keys W/S and Up/Down |

## Ground rules

- Anything that crosses between blocks is written in `docs/interfaces.md` first.
- The renderer only reads game state, it never changes it.
- Game state updates once per frame tick.
- `main` always builds.
- A block goes into `main` only after its unit testbench passes.
- The Vivado project is never committed. Rebuild it with `scripts/`.
- Extensions (BLE controller, high scores, NN opponent) stay out of the core build. The game works without them.

## Build and simulate

To be added once `scripts/` exists.
