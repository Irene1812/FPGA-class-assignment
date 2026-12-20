# FPGA Dual Counter Overview

- The design consists of a clock divider, an FSM, and two counter processes.
  State S0 counts up from 0 to 9, while State S1 counts down from 9 to 0.
  The speed_sel input switches the counting speed between 1 Hz and 4 Hz.
- 設計包含時脈除頻器、有限狀態機（FSM）及兩個計數器程序。
  State S0 執行遞增計數（0 到 9），State S1 執行遞減計數（9 到 0）。
  透過 speed_sel 輸入切換計數速度，可選擇 1 Hz 或 4 Hz。
- Watch the demo video on YouTube: https://youtu.be/wYiR5AxU_Kg

</br><img width="1420" height="314" alt="2-1" src="https://github.com/user-attachments/assets/e8cfe6df-7a88-4595-bccb-b47a89435499" /></br>

**1. Clock Divider（時脈除頻器）**
   - Input: clk, rst, speed_sel
   - Output: tick_en
   - Selects the clock division value according to speed_sel and generates an enable pulse at either 1 Hz (slow) or 4 Hz (fast).
   - 根據 speed_sel 選擇不同的除頻值，產生 1 Hz（慢速）或 4 Hz（快速）的致能脈衝訊號。

**2. FSM Process（有限狀態機程序）**
   - Input: clk, rst, tick_en, cnt1, cnt2
   - Output: current_state
   - Controls the state transitions between S0 and S1 according to the counter values.
   - 根據計數器的數值，控制 S0 和 S1 之間的狀態轉換。

**3. Counter 1 Process（計數器 1 程序）**
   - Input: clk, rst, tick_en, current_state
   - Output: cnt1
   - Performs count-up operation from 0 to 9 when the current state is S0.
   - 當目前狀態為 S0 時，執行遞增計數（0 到 9）。

**4. Counter 2 Process（計數器 2 程序）**
   - Input: clk, rst, tick_en, current_state
   - Output: cnt2
   - Performs count-down operation from 9 to 0 when the current state is S1.
   - 當目前狀態為 S1 時，執行遞減計數（9 到 0）

</br><img width="1420" height="435" alt="2-3" src="https://github.com/user-attachments/assets/76f22157-c263-49e1-b483-ca6a6ab3eaee" />
<img width="1420" height="349" alt="4" src="https://github.com/user-attachments/assets/acf05dde-e145-4aa9-b0a6-e3a157a7bcfe" />
<img width="1420" height="448" alt="2-2" src="https://github.com/user-attachments/assets/e3b7facb-2dee-4d89-867f-1d19364108d8" />
<img width="1420" height="566" alt="5" src="https://github.com/user-attachments/assets/052640eb-89c6-454b-8b10-abf3a005f888" /></br>

### Simulation Waveform
<img width="1548" height="230" alt="simulation_waveform_dual_counetr" src="https://github.com/user-attachments/assets/ca059639-a001-4a5e-9d37-4e8062919af0" />
