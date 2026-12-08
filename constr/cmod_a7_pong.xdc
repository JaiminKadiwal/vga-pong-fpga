## cmod_a7_pong.xdc
## Pins for VGA Pong on the Cmod A7 35T: 12 MHz clock (L17), VGA Pmod on JA (same pins as
## the VGA mini lab), 4 external buttons (active low, internal pull-ups).
## Pin names from the Digilent Cmod A7 master XDC.

## 12 MHz clock
set_property -dict { PACKAGE_PIN L17   IOSTANDARD LVCMOS33 } [get_ports { clk_12 }]; #IO_L12P_T1_MRCC_14 Sch=gclk
create_clock -add -name sys_clk_pin -period 83.33 -waveform {0 41.66} [get_ports { clk_12 }];

## VGA Pmod on header JA
set_property -dict { PACKAGE_PIN G17   IOSTANDARD LVCMOS33 } [get_ports { red[0] }];   #Sch=ja[1]
set_property -dict { PACKAGE_PIN H17   IOSTANDARD LVCMOS33 } [get_ports { red[1] }];   #Sch=ja[7]
set_property -dict { PACKAGE_PIN G19   IOSTANDARD LVCMOS33 } [get_ports { green[0] }]; #Sch=ja[2]
set_property -dict { PACKAGE_PIN H19   IOSTANDARD LVCMOS33 } [get_ports { green[1] }]; #Sch=ja[8]
set_property -dict { PACKAGE_PIN N18   IOSTANDARD LVCMOS33 } [get_ports { blue[0] }];  #Sch=ja[3]
set_property -dict { PACKAGE_PIN J19   IOSTANDARD LVCMOS33 } [get_ports { blue[1] }];  #Sch=ja[9]
set_property -dict { PACKAGE_PIN K18   IOSTANDARD LVCMOS33 } [get_ports { hsync }];    #Sch=ja[10]
set_property -dict { PACKAGE_PIN L18   IOSTANDARD LVCMOS33 } [get_ports { vsync }];    #Sch=ja[4]

## Buttons, PLACEHOLDER pins: DIP pins 1 to 4. Change these to match the controller wiring.
## Pull-ups keep an unwired pin at 1 = not pressed. A button pulls its pin to GND.
set_property -dict { PACKAGE_PIN M3    IOSTANDARD LVCMOS33 PULLUP true } [get_ports { btn[0] }]; #P1 up,   Sch=pio[01]
set_property -dict { PACKAGE_PIN L3    IOSTANDARD LVCMOS33 PULLUP true } [get_ports { btn[1] }]; #P1 down, Sch=pio[02]
set_property -dict { PACKAGE_PIN A16   IOSTANDARD LVCMOS33 PULLUP true } [get_ports { btn[2] }]; #P2 up,   Sch=pio[03]
set_property -dict { PACKAGE_PIN K3    IOSTANDARD LVCMOS33 PULLUP true } [get_ports { btn[3] }]; #P2 down, Sch=pio[04]
