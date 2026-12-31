# FPGA Breathing Light + Breathing Speed Control (Slow/Fast)

- Watch the demo video on YouTube: https://youtu.be/fdh5KdrUSqo

## 1. Project Requirements

- Design an FPGA-based breathing LED system using PWM.
- Support two breathing modes: Slow Mode and Fast Mode.
- Use SW7 as an active-low reset switch.
- Use SW6 to select the breathing speed.
- Automatically increase and decrease LED brightness.
- Maintain a constant PWM period of 255 clock cycles.

## 2. System Analysis

### Module 1 - breathing_light

**1. Process 1 - sync_mode**
   - Input: clk, rst, mode_sel
   - Output: mode_ff1, mode_sync
   - Synchronizes the external mode selection signal with the FPGA clock domain using a two-stage flip-flop synchronizer.

**2. Process 2 - active_div_select**
   - Input: mode_sync, STEP_DIVIDER, FAST_FACTOR
   - Output: active_div
   - Selects the clock division value according to the selected breathing mode.
     - Slow Mode: STEP_DIVIDER
     - Fast Mode: STEP_DIVIDER / FAST_FACTOR

**3. Process 3 - clock_divider**
   - Input: clk, rst, active_div
   - Output: divider_cnt, step_tick
   - Generate a one-clock-cycle enable pulse at each brightness update interval.

**4. Process 4 - FSM_top**
   - Input: clk, rst, UB1, MIN, MAX
   - Output: state
   - Control the brightness direction by switching between dimming (DK) and brightening (BR) states.

**5. Process 5 - Upper_bound1**
   - Input: clk, rst, step_tick, state, UB1, MIN, MAX
   - Output: UB1
   - Decrease or increase UB1 to control the PWM high-time and LED brightness.

**6. Process 6 - Upper_bound2**
   - Input: clk, rst, step_tick, state, UB2, MIN, MAX
   - Output: UB2
   - Adjust UB2 in the opposite direction of UB1 to maintain the constant PWM period.

**7. Additional Logic – PWM Reset Control**
   - Input: rst, pwm_t
   - Output: pwm
   - Force the PWM output LOW during reset to keep the LED turned off.

### Module 2 - dual_counter

**1. Input Conversion - up1_u / up2_u**
   - Input: up1, up2
   - Output: up1_u, up2_u
   - Convert the input upper-bound values from STD_LOGIC_VECTOR to unsigned for arithmetic operations.

**2. Counter Output Conversion - count1 / count2**
   - Input: count1_t, count2_t
   - Output: count1, count2
   - Convert the internal counter values from unsigned to STD_LOGIC_VECTOR.

**3. PWM Signal Generation - PWM Output Logic**
   - Input: up1_u, state
   - Output: pwm_t, pwm
   - Generate the PWM output according to the upper-bound values and current PWM state, including 0% and 100% duty-cycle conditions.

**4. Process 1 - FSM**
   - Input: clk, rst, up1_u, up2_u, count1_t, count2_t
   - Output: state
   - Control the PWM phase by switching between LOW and HIGH states according to the counter values and upper bounds.

**5. Process 2 - counter1**
   - Input: clk, rst, state, up1_u, up2_u, count1_t
   - Output: count1_t
   - Count clock cycles during the LOW phase and reset the counter when the LOW interval is completed.

**6. Process 3 - counter2**
   - Input: clk, rst, state, up1_u, up2_u, count2_t
   - Output: count2_t
   - Count clock cycles during the HIGH phase and reset the counter when the HIGH interval is completed.

### Timing Parameters

The FPGA clock is 100 MHz (10 ns per cycle). Since UB1 + UB2 = 255 at all times, the PWM period stays constant while only the duty cycle changes.

| Parameter | Slow Mode (SW6 = LOW) | Fast Mode (SW6 = HIGH) |
|---|---|---|
| active_div | 1,000,000 | 200,000 |
| Brightness update interval | 10 ms | 2 ms |
| Dimming time (UB1: 255 → 0) | ≈ 2.55 s | ≈ 0.51 s |
| Brightening time (UB1: 0 → 255) | ≈ 2.55 s | ≈ 0.51 s |
| Full breathing cycle | ≈ 5.10 s | ≈ 1.02 s |
| PWM period | 255 cycles = 2.55 µs (≈ 392.16 kHz) | 255 cycles = 2.55 µs (≈ 392.16 kHz) |
| Duty cycle | UB1 / 255 | UB1 / 255 |

## 3. Design Diagrams

<img width="1400" height="389" alt="3-1" src="https://github.com/user-attachments/assets/b79806b8-7411-47de-92ee-7e7fabe81a2a" />
<img width="1400" height="895" alt="3-2" src="https://github.com/user-attachments/assets/702f2a66-f3d3-4f88-94bc-d731d100c925" />
<img width="1400" height="593" alt="3-3" src="https://github.com/user-attachments/assets/75d89014-332e-4529-b4d9-2a089c39f7a2" />
<img width="1401" height="405" alt="4" src="https://github.com/user-attachments/assets/6ae60215-1384-47a0-bba1-f1f537b53aff" />
<img width="1399" height="600" alt="5" src="https://github.com/user-attachments/assets/d0c30d2c-9bd4-401e-9627-5982e38efd7b" />
<img width="1400" height="572" alt="6" src="https://github.com/user-attachments/assets/9e1dcb27-5f6a-4c04-a623-c0beb31bdf71" />

## 4. Project File Structure

| File Name | Type | Description |
|---|---|---|
| `top_breathing_light.vhd` | VHDL Design | Top-level module; connects the breathing light design to the FPGA board inputs and LED outputs. |
| `breathing_light.vhd` | VHDL Design | Main breathing light module; controls PWM generation and LED brightness fading. |
| `dual_counter.vhd` | VHDL Design | PWM generator submodule; uses an FSM with two counters to generate the PWM output from UB1/UB2. |
| `tb_breathing_light.vhd` | VHDL Testbench | Simulation testbench; verifies reset, speed selection, PWM operation, and LED breathing behavior. |
| `BL.xdc` | XDC Constraints | Defines FPGA pin assignments for the clock, switches, and LED outputs on the EGO-XZ7 board. |

## 5. Board Operation

| Step | Switch / LED | Operation | Description |
|:---:|:---:|---|---|
| 1 | SW7 = LOW | Reset | Resets the system. |
| 2 | SW7 = HIGH | Start | Releases reset and starts the system. |
| 3 | SW6 = LOW | Slow Mode | Selects the slow breathing speed. |
| 4 | SW6 = HIGH | Fast Mode | Selects the fast breathing speed. |
| 5 | LED | Breathing Effect | LED brightness smoothly increases and decreases using PWM control. |
| 6 | LED | Continuous Operation | The breathing effect repeats continuously until the system is reset. |

## 6. Expected Results

- LED brightness smoothly increases and decreases continuously.
- Slow Mode produces a slower breathing effect.
- Fast Mode produces a faster breathing effect.
- The LED turns off when reset is activated.
- PWM maintains a constant period while the duty cycle changes.
- The system operates continuously without manual brightness adjustment.

## 7. Predicted Visual Simulation

<img width="2600" height="1500" alt="breathing_light_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/d5310e3b-c0cf-40e0-9872-2365e2a6ba80" />
