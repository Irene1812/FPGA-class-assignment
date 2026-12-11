## EGO-XZ7 PL Clock: 100 MHz
set_property PACKAGE_PIN Y9 [get_ports clk]
set_property IOSTANDARD LVCMOS25 [get_ports clk]
create_clock -period 10 [get_ports clk]

## Center Button: BTNC
set_property -dict { PACKAGE_PIN P16 IOSTANDARD LVCMOS33 } [get_ports { rst }]

## User LED: LED0
set_property -dict { PACKAGE_PIN T22 IOSTANDARD LVCMOS33 } [get_ports { pwm }]