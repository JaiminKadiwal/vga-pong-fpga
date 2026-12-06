# Status

Every RTL file exists. Done files are written and reviewed. The other files only have a comment
saying what the block does; ports for each block are in [interfaces.md](interfaces.md).

| Block | File | Status | Needs first | Owner |
|---|---|---|---|---|
| Shared types and constants | `rtl/pkg/pong_pkg.vhd` | In progress, provisional names in | Rest of the checklist in `rtl/pkg/README.md` | Farren |
| clocking | `rtl/platform/clocking.vhd` | Done | | Jaimin |
| sync | `rtl/platform/sync.vhd` | Done | | Jaimin |
| vga_timing | `rtl/video/vga_timing.vhd` | Done | | Jaimin |
| debounce | `rtl/platform/debounce.vhd` | Done | | Jaimin |
| buttons | `rtl/platform/buttons.vhd` | Done | | Jaimin |
| paddle | `rtl/game/paddle.vhd` | Written, compiles | Unit testbench next | Jaimin |
| cpu_player | `rtl/game/cpu_player.vhd` | Empty | Delay and speed cap numbers (one difficulty) | |
| ball | `rtl/game/ball.vhd` | Written, compiles | Unit testbench next | Jaimin |
| game_fsm | `rtl/game/game_fsm.vhd` | Written, compiles | Unit testbench next | Jaimin |
| renderer | `rtl/video/renderer.vhd` | Empty | `docs/renderer.md`: pipeline delays, font ROM, layout | |
| pong_top | `rtl/top/pong_top.vhd` | Empty | All blocks | |
| Pins | `constr/cmod_a7_pong.xdc` | Empty | The 4 button pins | |

Not started yet: unit testbenches (`tb/unit/`), system testbench (`tb/system/`), build and flash
scripts (`scripts/`), verification plan (`docs/verif_plan.md`).

No golden model: there isn't time before the demo. Each block's testbench checks it against the
numbers in its design doc instead.
