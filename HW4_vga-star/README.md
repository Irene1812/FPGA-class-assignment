# FPGA Basic VGA Scanner Overview

- Watch the demo video on YouTube: https://youtu.be/eRfnjY0Eh38

## Project Requirements

- Design a VGA display system with **1280 × 720** resolution.
- Generate three star-shaped objects at fixed screen positions.
- Implement star shape detection using the Ray Casting Algorithm.
- Design a color exchange mechanism for the three stars.
- Change the star colors every 60 complete VGA frames.
- Generate RGB and synchronization signals for VGA output.

## System Analysis

- VGA Timing Control: Uses horizontal and vertical counters to generate VGA scanning coordinates and synchronization signals.
- Pixel Clock Generation: Converts the system clock into a pixel enable signal to control the screen scanning speed.
- Star Shape Detection: Employs the Ray Casting Algorithm to determine whether the current pixel lies inside a five-pointed star.
- Star Color Exchange: Uses `color_phase` to control the sequence in which the colors of the three stars are swapped.
- Frame Counting: Updates the color phase after every 60 completed VGA frames.
- RGB Output Generation: Generates RGB signals and displays the star patterns.

## Expected Results

- Three five-pointed stars are displayed normally.
- The three stars cycle through color changes in a set order.
- The colors switch every 60 complete frames.
- VGA synchronization signals and RGB output function correctly.
- |Color Phase|Red Star |Green Star |Blue Star |
  | --------- | ------- | --------- | -------- |
  |0	        |Red	   |Green	   |Blue      |
  |1	        |Green	   |Blue	      |Red       |
  |2	        |Blue	   |Red	      |Green     |

<img width="1917" height="843" alt="image" src="https://github.com/user-attachments/assets/75f62a60-286f-43c6-8dbd-80f4a78a017d" />

</br><img width="1200" height="312" alt="4-1" src="https://github.com/user-attachments/assets/b12e33ce-0798-486e-94e6-0e1e35bc28aa" />
<img width="1200" height="500" alt="2" src="https://github.com/user-attachments/assets/4a4e02e4-027b-4f48-928d-35f4e58f4ccb" />
<img width="1200" height="388" alt="3" src="https://github.com/user-attachments/assets/8cce555a-97d5-485f-8712-2c8ed5045242" />
<img width="1200" height="941" alt="4" src="https://github.com/user-attachments/assets/bf70c106-bf45-4214-816e-fd3ed39ecdb4" /></br>

## Module - vga_star

**1. Process 1 - PIXEL_CLOCK**
   - Input: clk, rst, pixel_acc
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
   - Output: color_frame_counter, color_phase
   - Count 60 complete VGA frames and update the color phase to control the starcolor exchange animation.

**5. Process 5 - RGB_OUTPUT**
   - Input: x_count, y_count, color_phase, STAR_X, STAR_Y, RED_X, RED_Y, GREEN_X, GREEN_Y, BLUE_X, BLUE_Y
   - Output: red[3:0], green[3:0], blue[3:0]
   - Detect star shapes using the point_in_star() function and generate RGB pixel colors.
   - Exchange the colors of the three stars according to the current color phase.
   - Output black during the blanking area.

**6. Function – Point in Star (Ray Casting Algorithm)**
   - Input: px, py, cx, cy, STAR_X, STAR_Y
   - Output: inside (TRUE / FALSE)
   - Calculate the 10 star vertices and use the Ray Casting Algorithm to detect whether the current pixel is inside the star polygon.

