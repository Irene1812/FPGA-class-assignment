# FPGA Dual Counter + Counting Speed Control (Sloww/Fast)

- Watch the demo video on YouTube: https://youtu.be/wYiR5AxU_Kg

## Project Requirements

- Design an FPGA-based dual counter system.
- Use SW7 as the reset switch.
- Use SW6 to select counting speed.
- Support two counting speeds: Slow (1 Hz) and Fast (4 Hz).
- State S0: Count upward from 0 to 9.
- State S1: Count downward from 9 to 0.
- Automatically switch between the two counting states.
- Display both counter values and the current state.

## System Analysis

**1. Process 1 - clk_divider**
   - Input: clk, rst, speed_sel, DIV_SLOW, DIV_FAST
   - Output: div_cnt, tick_en
   - Generate counting enable pulses according to the selected counting speed.

**2. Process 2 - FSM**
   - Input: clk, rst, tick_en, current_state, cnt1, cnt2, MAX, MIN
   - Output: current_state
   - Controls state transitions between S0 and S1 according to the counter values.

**3. Process 3 - counter1**
   - Input: clk, rst, tick_en, current_state, cnt1, MAX, MIN
   - Output: cnt1
   - Count upward from 0 to 9 when the system is in State S0.

**4. Process 4 - counter2**
   - Input: clk, rst, tick_en, current_state, cnt2, MAX, MIN
   - Output: cnt2
   - Count downward from 9 to 0 when the system is in State S1.

**5. Output Assignment**
   - Input: cnt1, cnt2, current_state
   - Output: cnt1_o, cnt2_o, state
   - Connect internal counter values and FSM state to external output ports.

## Board Operation

- Reset: Set SW7 to HIGH to reset.
- Slow Mode: Set SW6 to LOW (1 Hz).
- Fast Mode: Set SW6 to HIGH (4 Hz).
- State S0: Counter 1 counts from 0 to 9.
- State S1: Counter 2 counts from 9 to 0.
- Auto Switch: Automatically alternates between S0 and S1.

</br><img width="1420" height="314" alt="2-1" src="https://github.com/user-attachments/assets/e8cfe6df-7a88-4595-bccb-b47a89435499" />
<img width="1420" height="435" alt="2-3" src="https://github.com/user-attachments/assets/76f22157-c263-49e1-b483-ca6a6ab3eaee" />
<img width="1420" height="349" alt="4" src="https://github.com/user-attachments/assets/acf05dde-e145-4aa9-b0a6-e3a157a7bcfe" />
<img width="1420" height="448" alt="2-2" src="https://github.com/user-attachments/assets/e3b7facb-2dee-4d89-867f-1d19364108d8" />
<img width="1420" height="566" alt="5" src="https://github.com/user-attachments/assets/052640eb-89c6-454b-8b10-abf3a005f888" /></br>

## Expected Results

- Counter 1 increases from 0 to 9.
- Counter 2 decreases from 9 to 0.
- Automatically switches between S0 and S1.
- Slow mode counts once per second.
- Fast mode counts approximately four times per second.
- Both counter values and current state are displayed correctly.
<img width="2520" height="1208" alt="dual_counter_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/d9e12cdc-f546-4302-90f8-071096aa0ba5" />

## Vivado Simulation Waveform
<img width="1548" height="230" alt="simulation_waveform_dual_counetr" src="https://github.com/user-attachments/assets/ca059639-a001-4a5e-9d37-4e8062919af0" />
