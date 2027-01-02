

set_property PACKAGE_PIN Y9 [get_ports {clk}]
set_property IOSTANDARD LVCMOS25 [get_ports {clk}]
create_clock -name sys_clk -period 10.000 [get_ports {clk}]

# Reset SW7, high = reset
set_property PACKAGE_PIN M15 [get_ports {rst}]
set_property IOSTANDARD LVCMOS25 [get_ports {rst}]

# Role selection SW6: high = Master, low = Slave
set_property PACKAGE_PIN H17 [get_ports {role_sw}]
set_property IOSTANDARD LVCMOS25 [get_ports {role_sw}]

# Status switches SW0-SW3
set_property PACKAGE_PIN F22 [get_ports {sw[0]}]
set_property PACKAGE_PIN G22 [get_ports {sw[1]}]
set_property PACKAGE_PIN H22 [get_ports {sw[2]}]
set_property PACKAGE_PIN F21 [get_ports {sw[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {sw[*]}]

# LEDs LED0-LED7, active high
set_property PACKAGE_PIN T22 [get_ports {led[0]}]
set_property PACKAGE_PIN T21 [get_ports {led[1]}]
set_property PACKAGE_PIN U22 [get_ports {led[2]}]
set_property PACKAGE_PIN U21 [get_ports {led[3]}]
set_property PACKAGE_PIN V22 [get_ports {led[4]}]
set_property PACKAGE_PIN W22 [get_ports {led[5]}]
set_property PACKAGE_PIN U19 [get_ports {led[6]}]
set_property PACKAGE_PIN U14 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS25 [get_ports {led[*]}]

# I2C bus
set_property PACKAGE_PIN W20 [get_ports {sda}]
set_property IOSTANDARD LVCMOS25 [get_ports {sda}]
set_property PULLUP true [get_ports {sda}]

set_property PACKAGE_PIN W21 [get_ports {scl}]
set_property IOSTANDARD LVCMOS25 [get_ports {scl}]
set_property PULLUP true [get_ports {scl}]
