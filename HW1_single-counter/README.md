# FPGA Single Counter + START/STOP Switch

- Watch the demo video on YouTube: https://youtu.be/cckHYGzxbsU

## 1. Project Requirements

- Design an FPGA-based counter system with two operating states.
- Use SW7 as the reset switch.
- Use SW6 to control Pause and Start functions.
- State A: Count upward from 0 to 9.
- State B: Count downward from 128 to 16.
- Use a clock divider to generate a 0.25-second counting interval.
- Automatically switch between State A and State B.
- Display the current counting value using LEDs.

## 2. Counter Modes

| Mode | Counting Range | Direction |
|:---:|:---:|:---:|
| State A | 0 → 9 | Up |
| State B | 128 → 16 | Down |

## 3. System Analysis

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

### Timing Parameters

The clock divider generates the counting interval: `Counting interval = (DIV_MAX + 1) / 100 MHz = 25,000,000 / 100 MHz = 0.25 s`

| Item | Calculation | Time |
|---|---|---:|
| One counting step | (24,999,999 + 1) / 100 MHz | 0.25 s |
| State A (0 → 9) | 10 values × 0.25 s | 2.50 s |
| State B (128 → 16) | 113 values × 0.25 s | 28.25 s |
| One full cycle | 2.50 s + 28.25 s | 30.75 s |

`tick_025s` is a one-clock-enable pulse, not a divided clock. The FSM and the
counter update only when `tick_025s = '1'` and `pause = '0'`. At the endpoint
tick, the state transition and the counter wrap happen at the same time: when
`count1_t = 9`, the FSM switches from A to B, and the LED jumps to 128; when
`count2_t = 16`, the FSM switches from B to A, and the LED returns to 0.

## 4. Design Diagrams

<img width="1400" height="310" alt="1-1" src="https://github.com/user-attachments/assets/6ac0d12f-bc9b-4594-a3f9-e5aaf7de07fd" />

*Figure 1-1: Breakdown Structure. `top_single_counter`*

<img width="1400" height="360" alt="1-2" src="https://github.com/user-attachments/assets/450036e9-676f-4fec-8786-e8949a848765" />

*Figure 1-2: AOV (Algorithm of Values).*

<img width="1400" height="469" alt="1-3" src="https://github.com/user-attachments/assets/b3cadc05-8be8-498c-85c4-1e3d5f378185" />

*Figure 1-3: Architectural Diagram.*

<img width="1400" height="398" alt="4" src="https://github.com/user-attachments/assets/723663d1-5533-464b-94e5-61fba0030f59" />

*Figure 4: FSM Diagram.*

<img width="1400" height="582" alt="1-5" src="https://github.com/user-attachments/assets/2768c551-2fb6-4214-aaef-dede8f6b8323" />

*Figure 1-5: MSC (Message Sequence Chart).*

## 5. Project File Structure

| File Name | Type | Description |
|---|---|---|
| `top_single_counter.vhd` | VHDL Design | Top-level module; connects the counter module to FPGA board inputs and outputs. |
| `single_counter.vhd` | VHDL Design | Main counter module; handles reset, pause/start control, State A counting (0–9), and State B counting (128–16). |
| `tb_single_counter.vhd` | VHDL Testbench | Simulation testbench; verifies reset, counting sequences, state operations, and pause/start functionality. |
| `SC.xdc` | XDC Constraints | Defines FPGA pin assignments for the clock, switches, and LED outputs on the EGO-XZ7 board. |

## 6. Board Operation

| Step | Switch / LED | Operation | Description |
|:---:|:---:|---|---|
| 1 | SW7 | Reset | Set SW7 to HIGH to reset the counter. |
| 2 | SW7 | Start | Set SW7 to LOW to release reset and start the system. |
| 3 | SW6 | Pause / Resume | Toggle SW6 to pause or resume the counter. |
| 4 | State A | Count Up | The counter starts from 0 and counts up to 9. |
| 5 | State B | Count Down | The counter starts from 128 and counts down to 16. |
| 6 | LED | Display | LEDs display the current counter values and operating state. |
| 7 | LED | Continuous Operation | The counter continues operating according to the selected state until paused or reset. |

## 7. Expected Results

- State A counts upward from 0 to 9.
- State B counts downward from 128 to 16.
- Automatically switches between the two states.
- LED displays the corresponding counter value.
- Counting pauses when SW6 is activated and resumes when released.
- Counter returns to its initial state when reset is activated.

## 8. Predicted Visual Simulation

<img width="2520" height="1251" alt="single_counter_predicted_visual_simulation" src="https://github.com/user-attachments/assets/17d5a089-0dce-45e9-843c-347b719f94e7" />



## Vivado Simulation Waveform

<img width="1548" height="296" alt="simulation_waveform_single_counter" src="https://github.com/user-attachments/assets/241e7964-d687-48df-9b52-a04f354bf01d" />

