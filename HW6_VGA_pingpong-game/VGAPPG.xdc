# ==========================================
# Clock (100 MHz)
# ==========================================
set_property PACKAGE_PIN Y9 [get_ports {clk}]
set_property IOSTANDARD LVCMOS25 [get_ports {clk}]
create_clock -name sys_clk -period 10.000 [get_ports {clk}]


# ==========================================
# Reset SW7
# High = Reset
# ==========================================
set_property PACKAGE_PIN M15 [get_ports {rst}]
set_property IOSTANDARD LVCMOS25 [get_ports {rst}]


# ==========================================
# Game Start Button BTNC
# ==========================================
set_property PACKAGE_PIN P16 [get_ports start_btn]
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


# ==========================================
# VGA Sync
# ==========================================
set_property -dict {PACKAGE_PIN V4 IOSTANDARD LVCMOS25} [get_ports hsync]
set_property -dict {PACKAGE_PIN U6 IOSTANDARD LVCMOS25} [get_ports vsync]

# ==========================================
# Red
# ==========================================
set_property -dict {PACKAGE_PIN V5 IOSTANDARD LVCMOS25} [get_ports {red[3]}]
set_property -dict {PACKAGE_PIN T4 IOSTANDARD LVCMOS25} [get_ports {red[2]}]
set_property -dict {PACKAGE_PIN AB7 IOSTANDARD LVCMOS25} [get_ports {red[1]}]
set_property -dict {PACKAGE_PIN AB4 IOSTANDARD LVCMOS25} [get_ports {red[0]}]

# ==========================================
# Green
# ==========================================
set_property -dict {PACKAGE_PIN AB5 IOSTANDARD LVCMOS25} [get_ports {green[3]}]
set_property -dict {PACKAGE_PIN AB1 IOSTANDARD LVCMOS25} [get_ports {green[2]}]
set_property -dict {PACKAGE_PIN AB2 IOSTANDARD LVCMOS25} [get_ports {green[1]}]
set_property -dict {PACKAGE_PIN AA7 IOSTANDARD LVCMOS25} [get_ports {green[0]}]

# ==========================================
# Blue
# ==========================================
set_property -dict {PACKAGE_PIN AB11 IOSTANDARD LVCMOS25} [get_ports {blue[3]}]
set_property -dict {PACKAGE_PIN U4 IOSTANDARD LVCMOS25} [get_ports {blue[2]}]
set_property -dict {PACKAGE_PIN T6 IOSTANDARD LVCMOS25} [get_ports {blue[1]}]
set_property -dict {PACKAGE_PIN R6 IOSTANDARD LVCMOS25} [get_ports {blue[0]}]