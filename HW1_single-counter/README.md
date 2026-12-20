# FPGA Single Counter Overview

- It consists of a clock divider, an FSM, and a counter process.
  The design supports count-up operation (0 to 9) in State A and count-down operation (128 to 16) in State B.
  The counting speed is controlled by a 0.25-second enable pulse, and the results are displayed on 8 LEDs.
- 設計包含時脈除頻器、有限狀態機（FSM）及計數器程序。
  State A 執行遞增計數（0 到 9），State B 執行遞減計數（128 到 16）。
  透過每 0.25 秒產生一次的致能脈衝控制計數速度，並將計數結果顯示於 8 個 LED 上。
- Watch the demo video on YouTube: https://youtu.be/cckHYGzxbsU

</br><img width="1400" height="310" alt="1-1" src="https://github.com/user-attachments/assets/6ac0d12f-bc9b-4594-a3f9-e5aaf7de07fd" /></br>

**1. Clock Divider（時脈除頻器）**
   - Input: clk, rst
   - Output: tick_025s
   - Generates a 0.25-second enable pulse by dividing the input clock frequency.
   - 透過降低輸入時脈頻率，產生每 0.25 秒一次的致能脈衝訊號。

**2. FSM Process（有限狀態機程序）**
   - Input: clk, rst, pause, tick_025s, count1_t, count2_t
   - Output: current_state
   - Controls the state transitions between State A and State B according to the counter values.
   - 根據計數器的數值，控制 State A 和 State B 之間的狀態轉換。

**3. Counter Process（計數器程序）**
   - Input: clk, rst, pause, tick_025s, current_state
   - Output: count1_t, count2_t
   - Performs count-up operation (0 to 9) in State A and count-down operation (128 to 16) in State B.
   - 根據目前的狀態執行不同的計數操作：在 State A 中進行遞增計數（0 到 9），在 State B 中進行遞減計數（128 到 16）。

</br><img width="1400" height="469" alt="1-3" src="https://github.com/user-attachments/assets/b3cadc05-8be8-498c-85c4-1e3d5f378185" />
<img width="1400" height="398" alt="4" src="https://github.com/user-attachments/assets/723663d1-5533-464b-94e5-61fba0030f59" />
<img width="1400" height="360" alt="1-2" src="https://github.com/user-attachments/assets/450036e9-676f-4fec-8786-e8949a848765" />
<img width="1400" height="582" alt="1-5" src="https://github.com/user-attachments/assets/2768c551-2fb6-4214-aaef-dede8f6b8323" /></br>

### Simulation Waveform
<img width="1548" height="296" alt="simulation_waveform_single_counetr" src="https://github.com/user-attachments/assets/241e7964-d687-48df-9b52-a04f354bf01d" />


