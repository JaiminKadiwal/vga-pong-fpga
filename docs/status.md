# Status

Every RTL file exists. Done files are written and reviewed. The other files only have a comment
saying what the block does; ports for each block are in [interfaces.md](interfaces.md).

| Block | File | Status | Needs first | Owner |
|---|---|---|---|---|
| Shared types and constants | `rtl/pkg/pong_pkg.vhd` | Empty | Golden model for real sizes and speeds | |
| clocking | `rtl/platform/clocking.vhd` | Done | | Jaimin |
| sync | `rtl/platform/sync.vhd` | Done | | Jaimin |
| vga_timing | `rtl/video/vga_timing.vhd` | Done | | Jaimin |
| debounce | `rtl/platform/debounce.vhd` | Empty | Copy from the Debounce mini lab, WIDTH 20 | |
| buttons | `rtl/platform/buttons.vhd` | Empty | sync, debounce | |
| paddle | `rtl/game/paddle.vhd` | Empty | Paddle speed and ramp numbers | |
| cpu_player | `rtl/game/cpu_player.vhd` | Empty | Easy and hard delay numbers | |
| ball | `rtl/game/ball.vhd` | Empty | `docs/ball.md`: collision rules, fixed-point format, angle and speed tables | |
| game_fsm | `rtl/game/game_fsm.vhd` | Empty | `docs/game_fsm.md`: state diagram | |
| renderer | `rtl/video/renderer.vhd` | Empty | `docs/renderer.md`: pipeline delays, font ROM, layout | |
| pong_top | `rtl/top/pong_top.vhd` | Empty | All blocks | |
| Pins | `constr/cmod_a7_pong.xdc` | Empty | Button pins | |

Not started yet: golden model (`model/`), unit testbenches (`tb/unit/`), system testbench
(`tb/system/`), build and flash scripts (`scripts/`), verification plan (`docs/verif_plan.md`).
