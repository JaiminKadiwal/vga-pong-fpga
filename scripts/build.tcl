# build.tcl
# Makes the Vivado project (sources linked, not copied) and builds it to a bitstream.
# Run from anywhere:
#   vivado -mode batch -source scripts/build.tcl -tclargs <project folder>
# The project folder should be outside the repo (Vivado files are not tracked).

set repo [file normalize [file join [file dirname [info script]] ..]]
set proj_dir [file normalize [lindex $argv 0]]

create_project pong $proj_dir -part xc7a35tcpg236-1 -force
set_property target_language VHDL [current_project]

# Packages first, then blocks, then the top
add_files -norecurse [list \
    $repo/rtl/pkg/game_types_pkg.vhd \
    $repo/rtl/pkg/vga_config_pkg.vhd \
    $repo/rtl/pkg/graphics_pkg.vhd \
    $repo/rtl/pkg/game_config_pkg.vhd \
    $repo/rtl/pkg/screen_config_pkg.vhd \
    $repo/rtl/platform/clocking.vhd \
    $repo/rtl/platform/sync.vhd \
    $repo/rtl/platform/debounce.vhd \
    $repo/rtl/platform/buttons.vhd \
    $repo/rtl/video/vga_timing.vhd \
    $repo/rtl/video/text_draw.vhd \
    $repo/rtl/video/renderer.vhd \
    $repo/rtl/game/paddle.vhd \
    $repo/rtl/game/ball.vhd \
    $repo/rtl/game/cpu_player.vhd \
    $repo/rtl/game/game_fsm.vhd \
    $repo/rtl/top/pong_top.vhd]
add_files -fileset constrs_1 -norecurse [list $repo/constr/cmod_a7_pong.xdc] ;# list: the path has spaces
set_property top pong_top [current_fileset]
update_compile_order -fileset sources_1

launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} { error "synthesis failed" }

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} { error "implementation failed" }

open_run impl_1
report_timing_summary -file $proj_dir/timing.rpt
report_utilization -file $proj_dir/utilization.rpt
puts "BUILD DONE: $proj_dir/pong.runs/impl_1/pong_top.bit"
