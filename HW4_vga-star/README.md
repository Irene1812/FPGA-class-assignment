# FPGA Basic VGA Scanner Overview

- Watch the demo video on YouTube: https://youtu.be/eRfnjY0Eh38

<img width="1200" height="312" alt="4-1" src="https://github.com/user-attachments/assets/b12e33ce-0798-486e-94e6-0e1e35bc28aa" /></br>

**1. Process - Pixel Clock Divider（時脈產生）**
   - Generates the pixel clock enable signal from the 100 MHz system clock.
   - Controls the pixel update rate for VGA display.
   - 將系統時脈轉換成 VGA 像素更新所需的 Enable Signal。

**2. Process - VGA Horizontal and Vertical Counters（座標計數）**
   - Generates horizontal (X) and vertical (Y) scanning coordinates.
   - Updates pixel positions according to the pixel clock enable signal.
   - Resets the horizontal counter at the end of each line and the vertical counter at the end of each frame.
   - 產生 VGA 掃描座標，控制每個像素的位置及畫面掃描順序。

**3. Process - VGA Synchronization Signals（同步訊號）**
   - Generates horizontal synchronization (HSYNC) and vertical synchronization (VSYNC) signals.
   - Defines the horizontal and vertical synchronization periods.
   - 根據 X、Y 座標產生水平與垂直同步訊號。

**4. Process - Star Color Exchange Timer（顏色切換控制）**
   - Counts completed VGA frames.
   - Changes the color phase every 60 frames.
   - Cycles through three color exchange phases.
   - 計算完整 VGA 畫面更新次數，每 60 個 Frame 切換一次星星顏色。

**5. Process - RGB Pixel Generation and Blanking Protection（RGB 顯示輸出）**
   - Determines whether the current pixel is inside the star shapes.
   - Assigns RGB colors according to the current color phase.
   - Outputs black during the blanking area.
   - 判斷目前像素是否位於星星內部，依照 Color Phase 輸出 RGB 顏色，並在非顯示區域輸出黑色。

**6. Function – Point in Star (Ray Casting Algorithm)**
   - Calculates the ten vertices of each star.
   - Determines whether the current pixel is inside or outside the star boundary.
   - Returns TRUE if the pixel is inside the star.
   - 利用 Ray Casting Algorithm（射線演算法），判斷目前掃描的像素座標是否位於星星的多邊形範圍內。

</br><img width="1200" height="500" alt="2" src="https://github.com/user-attachments/assets/4a4e02e4-027b-4f48-928d-35f4e58f4ccb" />
<img width="1200" height="388" alt="3" src="https://github.com/user-attachments/assets/8cce555a-97d5-485f-8712-2c8ed5045242" />
<img width="1200" height="941" alt="4" src="https://github.com/user-attachments/assets/bf70c106-bf45-4214-816e-fd3ed39ecdb4" /></br>

