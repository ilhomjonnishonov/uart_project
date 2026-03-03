## ============================================================
## Basys3 (Artix-7 XC7A35T) Constraint File
## UART Project - 9600 / 115200 baud
## ============================================================

## ---- Clock (100 MHz) ----
set_property PACKAGE_PIN W5      [get_ports clk]
set_property IOSTANDARD  LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk -period 10.00 -waveform {0 5} [get_ports clk]

## ---- Reset button (BTNC) ----
set_property PACKAGE_PIN U18     [get_ports rst_btn]
set_property IOSTANDARD  LVCMOS33 [get_ports rst_btn]

## ---- UART (via on-board USB-UART bridge FT2232HQ) ----
set_property PACKAGE_PIN B18     [get_ports rx]
set_property IOSTANDARD  LVCMOS33 [get_ports rx]

set_property PACKAGE_PIN A18     [get_ports tx]
set_property IOSTANDARD  LVCMOS33 [get_ports tx]

## ---- Switches ----
# SW0 - Baud select (0=9600, 1=115200)
set_property PACKAGE_PIN V17     [get_ports sw0]
set_property IOSTANDARD  LVCMOS33 [get_ports sw0]

## ---- LEDs ----
# LED[0] - RX activity (blinks on receive)
set_property PACKAGE_PIN U16     [get_ports {led[0]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {led[0]}]

# LED[1] - TX busy
set_property PACKAGE_PIN E19     [get_ports {led[1]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {led[1]}]

# LED[2] - Baud indicator (ON = 115200)
set_property PACKAGE_PIN U19     [get_ports {led[2]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {led[2]}]

# LED[3] - RX busy
set_property PACKAGE_PIN V19     [get_ports {led[3]}]
set_property IOSTANDARD  LVCMOS33 [get_ports {led[3]}]

## ============================================================
## Nexys A7 / Nexys 4 DDR alternative pin mapping (commented)
## Uncomment below and comment above if using Nexys board
## ============================================================
# Clock: E3   | Reset: N17   | RX: C4   | TX: D4
# SW0: J15    | LED[0]: H17  | LED[1]: K15 | LED[2]: J13 | LED[3]: N14
