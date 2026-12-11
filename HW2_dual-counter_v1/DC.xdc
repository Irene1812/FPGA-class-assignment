## clock
set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS25} [get_ports {clk}]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports {clk}]

## reset
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS25} [get_ports {rst}]

## Counter 1 output
set_property -dict {PACKAGE_PIN T22 IOSTANDARD LVCMOS25} [get_ports {cnt1_o[0]}]
set_property -dict {PACKAGE_PIN T21 IOSTANDARD LVCMOS25} [get_ports {cnt1_o[1]}]
set_property -dict {PACKAGE_PIN U22 IOSTANDARD LVCMOS25} [get_ports {cnt1_o[2]}]
set_property -dict {PACKAGE_PIN U21 IOSTANDARD LVCMOS25} [get_ports {cnt1_o[3]}]

## Counter 2 output
set_property -dict {PACKAGE_PIN V22 IOSTANDARD LVCMOS25} [get_ports {cnt2_o[0]}]
set_property -dict {PACKAGE_PIN W22 IOSTANDARD LVCMOS25} [get_ports {cnt2_o[1]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS25} [get_ports {cnt2_o[2]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS25} [get_ports {cnt2_o[3]}]