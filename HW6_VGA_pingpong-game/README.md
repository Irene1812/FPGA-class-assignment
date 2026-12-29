# FPGA Pingpong Game with VGA Scanner Overview

- 
- Watch the demo video on YouTube: 

## Game Operation Instructions

## Top-Level Module - top_pingpong_game

**1. Module 1 - pingpong_game**
   - See [Module 1 - pingpong_game](#module-1---pingpong_game) for more details.

2. Process - Direction_Decode

**3. Module 2 - VGA_Display**
   - See [Module 3 - vga_pingpong_game](#module-3---vga_pingpong_game) for more details.

## Module 1 - pingpong_game

**1. Process 1 – Clock_Divider**
   - Input: clk, rst
   - Output: move_tick, move counter
   - Generates a slower timing signal from the 100 MHz system clock.
   - Uses a counter to control the ball movement interval.
   - Generates a one-clock-cycle pulse (move_tick) when the counter reaches MOVE_DIVIDER - 1.
   - Provides the movement timing signal to the Game_Control and Ball_Movement modules.

**2. Process 2 – Button_Sync**
   - Input: clk, rst, start_btn, left_hit, right_hit
   - Output: start_sync, left_sync, right_sync
   - Synchronizes asynchronous button inputs with the system clock.
   - Uses two flip-flops for each button to reduce metastability.
   - Synchronizes the start, left hit, and right hit button signals.
   - Provides stable clock-domain signals to the Button_Debounce process.

**3. Process 3 – Button_Debounce**
   - Input: clk, rst, start_sync, left_sync, right_sync
   - Output: start_hit_pulse, left_hit_pulse, right_hit_pulse
   - Filters mechanical bouncing from the button inputs.
   - Uses independent counters to verify stable button signals.
   - Accepts a button state change only after it remains stable for DEBOUNCE_TIME clock cycles.
   - Generates one-clock-cycle pulses when buttons are pressed.
   - Provides clean button signals to the Game_Control module.

**4. Process 4 – Ball_Movement**
   - Input: clk, rst, game_state, move_tick, next_serve, start_hit_pulse
   - Output: ball
   - Controls the ball position based on the current game state.
   - Uses the move_tick signal to determine when the ball moves.
   - Shifts the ball from LED0 to LED7 during rightward movement.
   - Shifts the ball from LED7 to LED0 during leftward movement.
   - Holds the ball at the endpoint until the game controller determines the next action.
   - Sets the ball position according to the next serving player.

**5. Process 5 – LED_Output**
   - Input: game_state, ball, left_score, right_score
   - Output: ball[7:0]
   - Controls the 8 LED indicators according to the game state.
   - Displays the moving ball during RIGHT_MOVE and LEFT_MOVE.
   - Displays the initial ball position during WAIT_START.
   - Displays both players' scores during SCORE_SHOW, WAIT_SERVE and GAME_OVER.
   - Uses the upper four LEDs for the right player's score and the lower four LEDs for the left player's score.

**6. Game_Control Submodule**
   - See [Module 2 - game_control](#module-2---game_control) for more details.

**7. Process 5 – VGA Taps – Concurrent Signal Assignment**
   - Output signal: ball_out, game_state_out, next_serve_out, left_score_out, right_score_out
   - Exports internal game signals for VGA visualization.
   - Provides the current ball position and game state.
   - Provides the next serving player and both players' scores.
   - Allows the VGA display module to access game information without modifying the game control signals.

## Module 2 - game_control

**1. Process 1 – FSM**
   - Input: clk, rst, start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball, left_score_reg, right_score_reg
   - Output: state, next_serve_reg, score_display_counter
   - Controls the overall game flow using six game states.
   - Handles game start, ball movement, and player hit events.
   - Detects early hits and missed balls.
   - Determines the next serving player after each point.
   - Controls the score display duration.
   - Transitions to GAME_OVER when a player reaches 9 points.
   - Allows the game to restart after GAME_OVER.

**2. Process 2 - Score_Enable_Decode**
   - Input: state, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output: score_left_en, score_right_en
   - Decodes player hit events and ball movement conditions.
   - Detects early hits and missed balls.
   - Generates score enable signals for both players.
   - Enables the appropriate score counter according to the current game state.
   - Uses combinational logic to determine scoring events.

**3. Process 3 - Score_Counter**
   - Input: clk, rst, score_left_en, score_right_en, state, start_hit_pulse
   - Output: left_score_reg, right_score_reg
   - Maintains the left and right players' scores.
   - Increments the appropriate score when a scoring event occurs.
   - Receives score enable signals from Score_Enable_Decode.
   - Limits each player's score to a maximum of 9.
   - Resets both scores when the game restarts after GAME_OVER.
   - Provides updated score values to the LED and VGA display modules.

**4. Binary Conversion Function - to_binary4**
   - Inout: value
   - Output: result
   - Converts the integer score values into 4-bit binary format for external output signals.

## Module 3 - vga_pingpong_game

1. Process 1 – 
   - Input: clk, rst
   - Output:
