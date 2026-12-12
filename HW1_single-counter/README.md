# FPGA Single Counter Overview

- A single counter implemented using VHDL on FPGA. It consists of a clock divider, an FSM, and a counter process.
  The design supports count-up operation (0 to 9) in State A and count-down operation (128 to 16) in State B.
  The counting speed is controlled by a 0.25-second enable pulse, and the results are displayed on 8 LEDs.
- 使用 VHDL 在 FPGA 上實現的單一計數器。設計包含時脈除頻器、有限狀態機（FSM）及計數器程序。
  State A 執行遞增計數（0 到 9），State B 執行遞減計數（128 到 16）。
  透過每 0.25 秒產生一次的致能脈衝控制計數速度，並將計數結果顯示於 8 個 LED 上。
- **Watch the demo video on YouTube: https://youtu.be/cckHYGzxbsU**

</br><img width="1400" height="249" alt="1" src="https://github.com/user-attachments/assets/e8e6e3ae-9a6e-4f41-976d-5a355b1b4fc1" /></br>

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

</br><img width="1400" height="222" alt="2" src="https://github.com/user-attachments/assets/105c4f60-e712-496c-ba72-f0587a6cd7c8" />
<img width="1400" height="272" alt="3" src="https://github.com/user-attachments/assets/c6cf887e-ec28-4aed-83ac-55b124d46137" />
<img width="1400" height="414" alt="4" src="https://github.com/user-attachments/assets/b4471dc1-bdee-4481-82e8-959ac10a2b2f" />
<img width="1400" height="493" alt="5" src="https://github.com/user-attachments/assets/7514fcf7-0312-4499-aa73-01787faf3e02" /></br>

### Simulation Waveform
<img width="1548" height="296" alt="simulation_waveform_single_counetr" src="https://github.com/user-attachments/assets/241e7964-d687-48df-9b52-a04f354bf01d" />


