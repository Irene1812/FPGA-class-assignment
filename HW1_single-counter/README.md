# FPGA Single Counter + START/STOP Button

- Watch the demo video on YouTube: https://youtu.be/cckHYGzxbsU

## Project Requirements

- Design an FPGA-based counter system with two operating states.
- Use SW7 as the reset switch.
- Use SW6 to control Pause and Start functions.
- State A: Count upward from 0 to 9.
- State B: Count downward from 128 to 16.
- Use a clock divider to generate a 0.25-second counting interval.
- Automatically switch between State A and State B.
- Display the current counting value using LEDs.

## System Analysis

**1. Process 1 - clock_divider**
   - Input: clk, rst, DIV_MAX
   - Output: div_cnt, tick_025s
   - Divide the input clock and generate a 0.25-second enable pulse for the counter.

**2. Process 2 - FSM**
   - Input: clk, rst, pause, tick_025s, current_state, count1_t, count2_t
   - Output: current_state
   - Control the transition between State A and State B according to the counter values.

**3. Process 3 - counter**
   - Input: clk, rst, pause, tick_025s, current_state, COUNT1_MIN, COUNT1_MAX, COUNT2_MIN, COUNT2_MAX
   - Output: count1_t, count2_t
   - Perform upward counting from 0 to 9 in State A and downward counting from 128 to 16 in State B.

**4. Process 4 - LED_Display**
   - Input: current_state, count1_t, count2_t
   - Output: led_t
   - Select the appropriate counter value according to the current state and display it on the LEDs.

**5. Output Assignment**
   - Input: count1_t, count2_t, current_state, led_t
   - Output: count1, count2, state, led
   - Connect internal counter values, FSM state, and LED display data to external output ports.

## Board Operation
- Reset: SW7 = HIGH to reset.
- Start: SW6 = LOW to start counting.
- Pause: SW6 = HIGH to pause.
- State A: Count up from 0 to 9.
- State B: Count down from 128 to 16.
- Auto Switch: Automatically alternate between State A and State B.

</br><img width="1400" height="310" alt="1-1" src="https://github.com/user-attachments/assets/6ac0d12f-bc9b-4594-a3f9-e5aaf7de07fd" />
<img width="1400" height="469" alt="1-3" src="https://github.com/user-attachments/assets/b3cadc05-8be8-498c-85c4-1e3d5f378185" />
<img width="1400" height="398" alt="4" src="https://github.com/user-attachments/assets/723663d1-5533-464b-94e5-61fba0030f59" />
<img width="1400" height="360" alt="1-2" src="https://github.com/user-attachments/assets/450036e9-676f-4fec-8786-e8949a848765" />
<img width="1400" height="582" alt="1-5" src="https://github.com/user-attachments/assets/2768c551-2fb6-4214-aaef-dede8f6b8323" /></br>

## Expected Results

- State A counts upward from 0 to 9.
- State B counts downward from 128 to 16.
- Automatically switches between the two states.
- LED displays the corresponding counter value.
- Counting pauses when SW6 is activated and resumes when released.
- Counter returns to its initial state when reset is activated.
<img width="2520" height="1251" alt="single_counter_predicted_visual_simulation" src="https://github.com/user-attachments/assets/17d5a089-0dce-45e9-843c-347b719f94e7" />

## Vivado Simulation Waveform
<img width="1548" height="296" alt="simulation_waveform_single_counetr" src="https://github.com/user-attachments/assets/241e7964-d687-48df-9b52-a04f354bf01d" />

