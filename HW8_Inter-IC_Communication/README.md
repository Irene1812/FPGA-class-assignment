# FPGA Inter-IC Communication + Switch Exchange

- Watch the demo video on YouTube: 

## 1. Project Requirements

- Use two EGO-XZ7 FPGA boards for bidirectional I2C communication.
- Support Master and Slave operating modes.
- Transmit and receive 4-byte data packets.
- Exchange each board's switch status.
- Display local and remote switch status using LEDs.
- Verify received data and detect communication errors.
- Support role switching after system reset.

## 2. FPGA Configuration

| Item | Configuration |
|---|---|
| FPGA Board | EGO-XZ7 |
| FPGA Device | XC7Z020CLG484-2 |
| Development Tool | Vivado 2018.3 |
| HDL | VHDL |
| System Clock | 100 MHz |
| Clock Period | 10 ns |
| Communication Protocol | I2C |
| Slave Address | 1010000 |
| Data Length | 4 Bytes |

## 3. System Analysis



### Timing Parameters

| Parameter | Default Value | Description |
|---|---:|---|
| System Clock | 100 MHz | FPGA clock frequency |
| HALF_DIV | 500 | I2C clock divider |
| I2C Frequency | 100 kHz | I2C communication speed |
| N_BYTES | 4 | Number of transmitted bytes |
| EXCHANGE_TICKS | 1,000,000 | Data exchange interval (10 ms) |
| BLINK_TICKS | 25,000,000 | LED toggle interval (0.25 s) |

I2C Clock Frequency:

F_I2C = 100 MHz / (2 x HALF_DIV) = 100 kHz

## 4. Project File Structure

| File Name | Description |
|---|---|
| i2c_master_nbyte.vhd | I2C Master controller for multi-byte transmission and reception |
| i2c_slave_nbyte.vhd | I2C Slave controller for multi-byte transmission and reception |
| top_switch4_common.vhd | Common top-level module for Master/Slave selection |
| top_switch4_master.vhd | Master module for switch status transmission and reception |
| top_switch4_slave.vhd | Slave module for switch status transmission and reception |
| tb_switch4.vhd | Testbench for two-board I2C communication |
| i2c_2board.xdc | FPGA pin assignments and I/O constraints |

## 5. Board Operation

### Hardware Connection

Connect the two EGO-XZ7 FPGA boards as follows:

| Board A | Board B |
|---|---|
| SDA | SDA |
| SCL | SCL |
| GND | GND |

### Switch Configuration

| Switch | Function |
|---|---|
| SW7 | Reset control (HIGH = Reset) |
| SW6 | Operating mode selection |
| SW0-SW3 | 4-bit local data input |

### Operating Mode

| Board | SW6 Setting | Function |
|---|---|---|
| Board A | HIGH (1) | Master |
| Board B | LOW (0) | Slave |

To exchange roles, change the SW6 settings while reset is active, then release reset.

### LED Display

| LED | Function |
|---|---|
| LED7-LED4 | Local switch status |
| LED3-LED0 | Remote switch status |

- LED7-LED4 display the board's own SW3-SW0 status.
- LED3-LED0 display the switch status received from the other board.
- Blinking LEDs indicate a communication or data verification error.

## 6. Design Diagrams



## 7. Expected Results

- Both FPGA boards successfully communicate through the I2C bus.
- Each board displays its own switch status.
- Each board displays the remote board's switch status.
- Master and Slave roles can be exchanged after reset.
- Invalid received data is detected.
- Communication errors are indicated by blinking LEDs.

https://github.com/user-attachments/assets/4d72592e-dd00-4d8c-930e-31d2d6b097dd
