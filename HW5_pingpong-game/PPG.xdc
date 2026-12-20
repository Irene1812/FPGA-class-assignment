# ==========================================
# Clock (100 MHz)
# ==========================================
set_property PACKAGE_PIN Y9 [get_ports {clk}]
set_property IOSTANDARD LVCMOS25 [get_ports {clk}]
create_clock -name sys_clk -period 10.000 [get_ports {clk}]


# ==========================================
# Reset
# SW7 (M15)
# High = Reset
# ==========================================
set_property PACKAGE_PIN M15 [get_ports {rst}]
set_property IOSTANDARD LVCMOS25 [get_ports {rst}]


# ==========================================
# Game Start SW6
# ==========================================
set_property PACKAGE_PIN H17 [get_ports start_btn]
set_property IOSTANDARD LVCMOS25 [get_ports start_btn]


# ==========================================
# Player Buttons
# ==========================================

# Left Player - BTNL
set_property PACKAGE_PIN R16 [get_ports {left_hit}]
set_property IOSTANDARD LVCMOS25 [get_ports {left_hit}]

# Right Player - BTNR
set_property PACKAGE_PIN T18 [get_ports {right_hit}]
set_property IOSTANDARD LVCMOS25 [get_ports {right_hit}]


# ==========================================
# 8 LEDs
# ==========================================

set_property PACKAGE_PIN T22 [get_ports {led[0]}]
set_property PACKAGE_PIN T21 [get_ports {led[1]}]
set_property PACKAGE_PIN U22 [get_ports {led[2]}]
set_property PACKAGE_PIN U21 [get_ports {led[3]}]
set_property PACKAGE_PIN V22 [get_ports {led[4]}]
set_property PACKAGE_PIN W22 [get_ports {led[5]}]
set_property PACKAGE_PIN U19 [get_ports {led[6]}]
set_property PACKAGE_PIN U14 [get_ports {led[7]}]

set_property IOSTANDARD LVCMOS25 [get_ports {led[*]}]