# FPGA Dual Counter Overview

- A dual counter implemented using VHDL on FPGA.
  The design consists of a clock divider, an FSM, and two counter processes.
  State S0 counts up from 0 to 9, while State S1 counts down from 9 to 0.
  The speed_sel input switches the counting speed between 1 Hz and 4 Hz.
- 使用 VHDL 在 FPGA 上實現的雙計數器。設計包含時脈除頻器、有限狀態機（FSM）及兩個計數器程序。
  State S0 執行遞增計數（0 到 9），State S1 執行遞減計數（9 到 0）。
  透過 speed_sel 輸入切換計數速度，可選擇 1 Hz 或 4 Hz。
- Watch the demo video on YouTube: https://youtu.be/wYiR5AxU_Kg

</br><img width="1450" height="243" alt="1" src="https://github.com/user-attachments/assets/33a0b877-7db1-4c93-aa68-722ed8587cd8" /></br>

1. Clock Divider（時脈除頻器）
   - Input: clk, rst, speed_sel
   - Output: tick_en
   - Selects the clock division value according to speed_sel and generates an enable pulse at either 1 Hz (slow) or 4 Hz (fast).
   - 根據 speed_sel 選擇不同的除頻值，產生 1 Hz（慢速）或 4 Hz（快速）的致能脈衝訊號。

2. FSM Process（有限狀態機程序）
   - Input: clk, rst, tick_en, cnt1, cnt2
   - Output: current_state
   - Controls the state transitions between S0 and S1 according to the counter values.
   - 根據計數器的數值，控制 S0 和 S1 之間的狀態轉換。

3. Counter 1 Process（計數器 1 程序）
   - Input: clk, rst, tick_en, current_state
   - Output: cnt1
   - Performs count-up operation from 0 to 9 when the current state is S0.
   - 當目前狀態為 S0 時，執行遞增計數（0 到 9）。

4. Counter 2 Process（計數器 2 程序）
   - Input: clk, rst, tick_en, current_state
   - Output: cnt2
   - Performs count-down operation from 9 to 0 when the current state is S1.
   - 當目前狀態為 S1 時，執行遞減計數（9 到 0）

</br><img width="1450" height="225" alt="2" src="https://github.com/user-attachments/assets/892835a2-cee7-4c80-bac0-62e490230bf9" />
<img width="1450" height="382" alt="3" src="https://github.com/user-attachments/assets/4bfa821f-7a7c-4853-8682-1ca0f83688f3" />
<img width="1450" height="321" alt="4" src="https://github.com/user-attachments/assets/cf7f14b0-51be-44fd-8093-a47392d414c0" />
<img width="1450" height="496" alt="5" src="https://github.com/user-attachments/assets/b3aa9345-ca4c-4def-82b2-6001c5edcf8e" /></br>

### Simulation Waveform
<img width="1548" height="230" alt="simulation_waveform_dual_counetr" src="https://github.com/user-attachments/assets/ca059639-a001-4a5e-9d37-4e8062919af0" />
