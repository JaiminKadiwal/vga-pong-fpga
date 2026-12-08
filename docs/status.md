# Status

Every RTL file exists. Done files are written and reviewed. The other files only have a comment
saying what the block does; ports for each block are in [interfaces.md](interfaces.md).

| Block | File | Status | Needs first | Owner |
|---|---|---|---|---|
| Shared packages | `rtl/pkg/*_pkg.vhd` (5 files) | Done, values set to our physics | | Farren |
| clocking | `rtl/platform/clocking.vhd` | Done | | Jaimin |
| sync | `rtl/platform/sync.vhd` | Done | | Jaimin |
| vga_timing | `rtl/video/vga_timing.vhd` | Done | | Jaimin |
| debounce | `rtl/platform/debounce.vhd` | Done | | Jaimin |
| buttons | `rtl/platform/buttons.vhd` | Done | | Jaimin |
| paddle | `rtl/game/paddle.vhd` | Written, compiles | Unit testbench next | Jaimin |
| cpu_player | `rtl/game/cpu_player.vhd` | Written, simulated in a full vs computer match | | Jaimin |
| ball | `rtl/game/ball.vhd` | Written, compiles | Unit testbench next | Jaimin |
| game_fsm | `rtl/game/game_fsm.vhd` | Written, compiles | Unit testbench next | Jaimin |
| text_draw | `rtl/video/text_draw.vhd` | Written, simulated | | |
| renderer | `rtl/video/renderer.vhd` | Written, all 8 screens simulated | | |
| pong_top | `rtl/top/pong_top.vhd` | Written, cpu_player wired in, synthesizes | Pins from Farren's xdc | |
| Pins | `constr/cmod_a7_pong.xdc` | Header only | Clock, VGA and the 4 button pins | Farren |

Not started yet: unit testbenches (`tb/unit/`), system testbench (`tb/system/`), build and flash
scripts (`scripts/`), verification plan (`docs/verif_plan.md`).

No golden model: there isn't time before the demo. Each block's testbench checks it against the
numbers in its design doc instead.
