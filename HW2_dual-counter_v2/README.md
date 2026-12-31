# FPGA Dual Counter + Counting Speed Control (Slow/Fast)

- Watch the demo video on YouTube: https://youtu.be/wYiR5AxU_Kg

## 1. Project Requirements

- Design an FPGA-based dual counter system.
- Use SW7 as the reset switch.
- Use SW6 to select the counting speed.
- Support two counting speeds: Slow (1 Hz) and Fast (4 Hz).
- State S0: Count upward from 0 to 9.
- State S1: Count downward from 9 to 0.
- Automatically switch between the two counting states.
- Display both counter values and the current state.

## 2. System Analysis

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

### Timing Parameters

The counting interval is determined by the clock divider: `Counting interval = (DIV + 1) / 100 MHz`

| Mode | speed_sel | Divider | Calculation | Counting Interval | One State (10 Steps) | Full Cycle (20 Steps) |
|:---:|:---:|:---:|---|:---:|:---:|:---:|
| Slow | '0' | DIV_SLOW = 99,999,999 | 100,000,000 / 100 MHz | 1 s | 10 s | 20 s |
| Fast | '1' | DIV_FAST = 24,999,999 | 25,000,000 / 100 MHz | 0.25 s | 2.5 s | 5 s |

## 3. Design Diagrams

<img width="1420" height="314" alt="2-1" src="https://github.com/user-attachments/assets/e8cfe6df-7a88-4595-bccb-b47a89435499" />

*Figure 2-1: Breakdown Structure — module hierarchy of `top_dual_counter` and the processes inside `dual_counter`.*

<img width="1044" height="526" alt="4" src="https://github.com/user-attachments/assets/528dbbef-50b7-459b-a1ba-3e15a72ba106" />

*Figure 2-2: Algorithmic Operational View (AOV) — operational flow from the clock divider through the FSM to the two counters.*

<img width="791" height="439" alt="2" src="https://github.com/user-attachments/assets/09380180-10d0-485b-85e0-f8b6ea5bfc00" />

*Figure 2-3: Architectural Diagram — block connections and signal flow inside `dual_counter`.*

<img width="837" height="403" alt="3" src="https://github.com/user-attachments/assets/6268c5da-6104-48f6-971d-0a52e57b064d" />

*Figure 4: Finite State Machine (FSM) — state transitions between S0 (Counter 1 active) and S1 (Counter 2 active).*

<img width="1420" height="566" alt="5" src="https://github.com/user-attachments/assets/052640eb-89c6-454b-8b10-abf3a005f888" />

*Figure 5: Message Sequence Chart (MSC) — signal sequence for reset, State S0 counting, State S1 counting, and speed switching.*

## 4. Project File Structure

| File Name | Type | Description |
|---|---|---|
| `top_dual_counter.vhd` | VHDL Design | Top-level module; connects both counter modules to the FPGA board inputs and LED outputs. |
| `dual_counter.vhd` | VHDL Design | Main counter module; implements two counters with different counting speeds using separate clock dividers. |
| `tb_dual_counter.vhd` | VHDL Testbench | Simulation testbench; verifies reset operation, slow and fast counting modes, and counter behavior. |
| `DC.xdc` | XDC Constraints | Defines FPGA pin assignments for the clock, switches, and LED outputs on the EGO-XZ7 board. |

## 5. Board Operation

| Step | Switch / LED | Operation | Description |
|:---:|:---:|---|---|
| 1 | SW7 | Reset | Set SW7 to HIGH to reset both counters. |
| 2 | SW7 | Start | Set SW7 to LOW to release reset and start the counters. |
| 3 | SW6 | Speed Selection | Toggle SW6 to select between slow and fast counting speeds. The selected speed applies to both counters. |
| 4 | SW6 | Slow Counting | Set SW6 to LOW. Both counters use the slow clock divider (`DIV_SLOW = 99,999,999`) and count once per second. |
| 5 | SW6 | Fast Counting | Set SW6 to HIGH. Both counters use the fast clock divider (`DIV_FAST = 24,999,999`) and count four times per second. |
| 6 | LED | Display | LEDs display the current counter values. |
| 7 | LED | Continuous Operation | The two counters take turns counting: in State S0, Counter 1 counts up from 0 to 9 while Counter 2 holds 9; in State S1, Counter 2 counts down from 9 to 0 while Counter 1 holds 0. The cycle repeats until the system is reset. |

### Counting Speed

| Mode | Clock Divider | Counting Interval |
|:---:|:---:|:---:|
| Slow | 99,999,999 | 1 second |
| Fast | 24,999,999 | 0.25 seconds |

## 6. Expected Results

- Counter 1 increases from 0 to 9.
- Counter 2 decreases from 9 to 0.
- Automatically switches between S0 and S1.
- Slow mode counts once per second.
- Fast mode counts approximately four times per second.
- Both counter values and current state are displayed correctly.

## 7. Predicted Visual Simulation

<img width="2520" height="1208" alt="dual_counter_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/d9e12cdc-f546-4302-90f8-071096aa0ba5" />

## Vivado Simulation Waveform

<img width="1548" height="230" alt="simulation_waveform_dual_counetr" src="https://github.com/user-attachments/assets/ca059639-a001-4a5e-9d37-4e8062919af0" />
