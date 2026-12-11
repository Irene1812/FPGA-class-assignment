
# ==========================================
# Clock (100 MHz)
# ==========================================
set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS25} [get_ports {clk}]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports {clk}]


# ==========================================
# Reset SW7
# ==========================================
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS25} [get_ports {rst}]


# ==========================================
# Pause / Start SW6
# ==========================================
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS25} [get_ports {pause}]


# ==========================================
# LED Output (8-bit)
# State A : Display count1
# State B : Display count2
# ==========================================

set_property -dict {PACKAGE_PIN T22 IOSTANDARD LVCMOS25} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN T21 IOSTANDARD LVCMOS25} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN U22 IOSTANDARD LVCMOS25} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN U21 IOSTANDARD LVCMOS25} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN V22 IOSTANDARD LVCMOS25} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN W22 IOSTANDARD LVCMOS25} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS25} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS25} [get_ports {led[7]}]
