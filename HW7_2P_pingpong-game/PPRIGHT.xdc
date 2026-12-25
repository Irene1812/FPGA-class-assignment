# EGO-XZ7 right player, PLAYER_SIDE='1'
# JP1 VADJ default = 2.5V

# PL clock 100 MHz, Y9, oscillator powered by +3.3V
set_property PACKAGE_PIN Y9 [get_ports {clk}]
set_property IOSTANDARD LVCMOS33 [get_ports {clk}]
create_clock -name sys_clk -period 10.000 [get_ports {clk}]

# Reset SW7, high = reset, VADJ bank
set_property PACKAGE_PIN M15 [get_ports {rst}]
set_property IOSTANDARD LVCMOS25 [get_ports {rst}]

# Start BTNC, active high, VADJ bank
set_property PACKAGE_PIN P16 [get_ports {start_btn}]
set_property IOSTANDARD LVCMOS25 [get_ports {start_btn}]

# Right hit BTNU, active high, VADJ bank
set_property PACKAGE_PIN T18 [get_ports {hit_btn}]
set_property IOSTANDARD LVCMOS25 [get_ports {hit_btn}]

# LEDs LED0-LED7, active high
set_property PACKAGE_PIN T22 [get_ports {led[0]}]
set_property PACKAGE_PIN T21 [get_ports {led[1]}]
set_property PACKAGE_PIN U22 [get_ports {led[2]}]
set_property PACKAGE_PIN U21 [get_ports {led[3]}]
set_property PACKAGE_PIN V22 [get_ports {led[4]}]
set_property PACKAGE_PIN W22 [get_ports {led[5]}]
set_property PACKAGE_PIN U19 [get_ports {led[6]}]
set_property PACKAGE_PIN U14 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]

# DATA: J11 pin 4, W20, bank 33
# Wire J11-4 to J11-4, J11-20 GND to J11-20 GND.
# External 4.7k pull-up from DATA to +3.3V (J11 pin 1) on one board.
set_property PACKAGE_PIN W20 [get_ports {DATA}]
set_property IOSTANDARD LVCMOS33 [get_ports {DATA}]
set_property PULLUP true [get_ports {DATA}]
