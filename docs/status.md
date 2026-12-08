# Status

Every RTL file is written. Ports for each block are in [interfaces.md](interfaces.md).

| Block | File | Status | Needs first |
|---|---|---|---|
| Shared packages | `rtl/pkg/*_pkg.vhd` (5 files) | Done, values set to our physics | |
| clocking | `rtl/platform/clocking.vhd` | Done | |
| sync | `rtl/platform/sync.vhd` | Done | |
| vga_timing | `rtl/video/vga_timing.vhd` | Done | |
| debounce | `rtl/platform/debounce.vhd` | Done | |
| buttons | `rtl/platform/buttons.vhd` | Done | |
| paddle | `rtl/game/paddle.vhd` | Done, simulated in full-game runs | |
| ball | `rtl/game/ball.vhd` | Done, simulated in full-game runs | |
| game_fsm | `rtl/game/game_fsm.vhd` | Done, simulated in full-game runs | |
| cpu_player | `rtl/game/cpu_player.vhd` | Done, simulated in a full vs computer match | |
| text_draw | `rtl/video/text_draw.vhd` | Done, simulated | |
| renderer | `rtl/video/renderer.vhd` | Done, all 8 screens simulated | |
| pong_top | `rtl/top/pong_top.vhd` | Done, synthesizes | The pins in the xdc |
| Pins | `constr/cmod_a7_pong.xdc` | Header only | Clock, VGA and the 4 button pins |

Next: add the pins, build with `scripts/build.tcl`, and check the game on a VGA monitor.
