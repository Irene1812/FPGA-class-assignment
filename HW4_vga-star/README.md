# FPGA Basic VGA Scanner + Blinking Star

- Watch the demo video on YouTube: https://youtu.be/eRfnjY0Eh38

## 1. Project Requirements

- Design a VGA display system with **1280 × 720** resolution.
- Generate three star-shaped objects at fixed screen positions.
- Implement star shape detection using the Ray Casting Algorithm.
- Design a color exchange mechanism for the three stars.
- Change the star colors every 60 complete VGA frames.
- Generate RGB and synchronization signals for VGA output.

## 2. System Analysis

**1. Process 1 - PIXEL_CLOCK**
   - Input: clk, rst
   - Output: pixel_acc, pixel_tick
   - Divides the 100 MHz system clock using an accumulator.
   - Generates a pixel enable signal (pixel_tick).
   - Controls the VGA pixel scanning rate.

**2. Process 2 - VGA_COUNTER**
   - Input: clk, rst, pixel_tick
   - Output: x_count, y_count
   - Generate horizontal and vertical scanning coordinates for the VGA display.
   - x_count: 0 ~ 1649
   - y_count: 0 ~ 749

**3. Process 3 - SYNC_SIGNAL**
   - Input: x_count, y_count
   - Output: hsync, vsync
   - Generate horizontal and vertical synchronization signals according to VGA timing parameters.

**4. Process 4 - COLOR_CHANGE**
   - Input: clk, rst, pixel_tick, x_count, y_count
   - Output: color_phase
   - Count 60 complete VGA frames and update the color phase to control the starcolor exchange animation.

**5. Process 5 - RGB_OUTPUT**
   - Input: x_count, y_count, color_phase
   - Output: red[3:0], green[3:0], blue[3:0]
   - Detect star shapes using the point_in_star() function and generate RGB pixel colors.
   - Exchange the colors of the three stars according to the current color phase.
   - Output black during the blanking area.
   - The three stars are drawn at fixed centre coordinates:
     | Star | Centre (x, y) |
     |---|---|
     | Left | (320, 360) |
     | Center | (640, 360) |
     | Right | (960, 360) |
   - Each star vertex is the centre plus a relative offset from STAR_X / STAR_Y, so all three stars have the same shape.

**6. Function – Point in Star (Ray Casting Algorithm)**
   - Input: px, py, cx, cy, STAR_X, STAR_Y
   - Output: inside (TRUE / FALSE)
   - Calculate the 10 star vertices and use the Ray Casting Algorithm to detect whether the current pixel is inside the star polygon.

### VGA Timing Parameters

The pixel enable is generated from the 100 MHz system clock by an
accumulator, giving an average pixel rate of 74.25 MHz.

| Item | Calculation | Result |
|---|---|---|
| Horizontal total | 1280 + 110 + 40 + 220 | 1650 pixels |
| Vertical total | 720 + 5 + 5 + 20 | 750 lines |
| Pixels per frame | 1650 × 750 | 1,237,500 pixels |
| Line period | 1650 / 74.25 MHz | 22.22 µs |
| Frame period | 1,237,500 / 74.25 MHz | 16.67 ms (60 Hz) |
| hsync | x_count = 1390–1429, positive polarity | 40 pixels ≈ 0.54 µs |
| vsync | y_count = 725–729, positive polarity | 5 lines ≈ 111.1 µs |
| Colour change | 60 frames × 16.67 ms | every 1 s |
| Star centres | (320, 360), (640, 360), (960, 360) | fixed positions |

</br><img width="1243" height="282" alt="4-1" src="https://github.com/user-attachments/assets/20e6bdae-7ff9-482f-ab2e-67b6ddb9afdf" />
*Figure 1: Breakdown Structure — the five processes and the point_in_star function inside vga_star.*

<img width="1200" height="388" alt="3" src="https://github.com/user-attachments/assets/8cce555a-97d5-485f-8712-2c8ed5045242" />
*Figure 2: AOV Diagram — actions and calculations of each process, in code order.*

<img width="1200" height="500" alt="2" src="https://github.com/user-attachments/assets/4a4e02e4-027b-4f48-928d-35f4e58f4ccb" />
*Figure 3: Architectural Diagram — inputs at the front of each block; arrows show outputs.*

<img width="1200" height="941" alt="4" src="https://github.com/user-attachments/assets/bf70c106-bf45-4214-816e-fd3ed39ecdb4" />
*Figure 4: MSC Predicted Waveform — expected signal timing derived from the code constants; not a simulation screenshot.*

## 3. Project File Structure

| File Name | Type | Description |
|---|---|---|
| `vga_star.vhd` | VHDL Design | Main VGA module; generates VGA synchronization signals, controls star animation, and manages pixel color output. |
| `vga_star_tb.vhd` | VHDL Testbench | Simulation testbench; verifies VGA timing signals, star animation, and display behavior. |
| `VGA_star.xdc` | XDC Constraints | Defines FPGA pin assignments for the clock, reset switch, VGA synchronization signals, and RGB output pins. |

## 4. Board Operation

| Step | Switch / Output | Operation | Description |
|:---:|:---:|---|---|
| 1 | SW7 | Start | Set SW7 to LOW to reset the system. |
| 2 | SW7 | Reset | Set SW7 to HIGH to start the VGA display. |
| 3 | VGA Monitor | Display | Outputs the star animation on the VGA monitor. |
| 4 | VGA Monitor | Star Animation | Displays animated stars with changing colors. |
| 5 | VGA Output | Synchronization | Generates horizontal and vertical synchronization signals to maintain stable VGA display timing. |
| 6 | VGA Monitor | Continuous Operation | The star animation runs continuously until the system is reset. |

## 5. Expected Results

- Three five-pointed stars are displayed normally.
- The three stars cycle through color changes in a set order.
- The colors switch every 60 complete frames.
- VGA synchronization signals and RGB output function correctly.
- |Color Phase|Left Star |Center Star |Right Star |
  | --------- | ------- | --------- | -------- |
  |0	        |Red	    |Green	    |Blue      |
  |1	        |Green	  |Blue	      |Red       |
  |2	        |Blue	    |Red	      |Green     |

</br><img width="2400" height="785" alt="vga_star_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/5251f217-16ae-4bf3-a403-0bc0e90c9721" />
*Figure 5: Predicted Visual Simulation — expected monitor appearance for the three colour phases; a code-based prediction, not board evidence.*
