# FPGA Ping-Pong Game with VGA Scanner

- Watch the demo video on YouTube:

## Project Requirements

- Design a two-player ping-pong game using an FPGA.
- Implement ball movement using 8-bit one-hot encoding.
- Use physical buttons to control game start and player hits.
- Implement button synchronization and debouncing.
- Control game operation using a Finite State Machine (FSM).
- Detect successful hits, early hits, and missed balls.
- Automatically calculate and display player scores.
- Support serving direction control and game restart.
- Display ball position and scores through LEDs.
- Integrate VGA output for real-time graphical visualization.
- Display player names, scores, game states, ball animation, and movement direction.


## System Analysis

### Top-Level Module - top_pingpong_game

**1. Module 1 - pingpong_game**
   - See [Module 1 - pingpong_game](#module-1---pingpong_game) for more details.

**2. Process - Direction_Decode**
   - Input: game_state, next_serve
   - Output: direction_right
   - Determines the ball's moving direction based on the current game state and the next serving player.

**3. Module 2 - VGA_Display**
   - See [Module 3 - vga_pingpong_game](#module-3---vga_pingpong_game) for more details.

### Module 1 - pingpong_game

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

### Module 2 - game_control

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

### Module 3 - vga_pingpong_game

**1. Process 1 – Sync_Data**
   - Input: pixel_clk, rst, locked, ball, direction_right, game_state, left_score, right_score
   - Output: ball_sync1, ball_sync2, dir_sync1, dir_sync2, state_sync1, state_sync2, left_score_sync1, left_score_sync2, right_score_sync1, right_score_sync2
   - Synchronizes game information from the game logic clock domain to the VGA pixel clock domain using two-stage registers.
   - This process uses two-stage registers to synchronize game signals with the VGA pixel clock.

**2. Process 2 – Ball_Animation**
   - Input: pixel_clk, rst, locked, h_count, v_count, target_ball_x, anim_x
   - Output: anim_from_x, anim_to_x, anim_step
   - Controls smooth ball movement between its current position and target position using linear interpolation over multiple animation steps.
   - The animation starts or advances at the beginning of each VGA frame, when h_count = 0 and v_count = 0.

**3. Process 3 – Timing_Counter**
   - Input: pixel_clk, rst, locked
   - Output: h_count, v_count
   - Generates horizontal and vertical pixel coordinates for VGA display timing.
   - The horizontal counter increments every pixel clock. When it reaches the end of a line, it resets and increments the vertical counter.

**4. Process 4 – Pixel_Drawing**
   - Input: h_count, v_count, ball_x, dir_sync2, state_sync2, left_score_sync2, right_score_sync2, locked
   - Output: red_i, green_i, blue_i
   - Determines the RGB color of each pixel according to the current pixel coordinates and game information.
   - This is a combinational process. It calculates the RGB color values according to the current pixel coordinates without using a clock edge.

## Project File Structure

| File Name | Type | Description |
|---|---|---|
| `top_pingpong_game.vhd` | VHDL Design | Top-level module; integrates the game logic, direction decoding, LED outputs, and VGA display module. |
| `pingpong_game.vhd` | VHDL Design | Main game module; handles clock division, button synchronization, debouncing, ball movement, LED output, and game signal connections. |
| `game_control.vhd` | VHDL Design | Game control module; manages the FSM, hit detection, foul detection, scoring, serving direction, and game-over conditions. |
| `vga_pingpong_game.vhd` | VHDL Design | VGA display module; generates VGA timing signals, synchronizes game data, controls ball animation, and renders game graphics, player names, scores, and game states. |
| `tb_pingpong_game.vhd` | VHDL Testbench | Simulation testbench; verifies game initialization, ball movement, hit detection, scoring, and game state transitions. |
| `VGAPPG.xdc` | XDC Constraints | Defines FPGA pin assignments for the clock, reset switch, push buttons, LED outputs, VGA synchronization signals, and RGB outputs. |

## Board Operation

| Step | Component | Board Pin | Operation | Description |
|:---:|---|:---:|---|---|
| 1 | Reset | SW7 | Reset | Set SW7 to LOW to reset the game. |
| 2 | Start | BTNC | Start Game | Press BTNC to start the game or serve the next ball. |
| 3 | Left Player | BTND | Left Hit | Press BTND when the ball reaches LED0 to return it to the right side. |
| 4 | Right Player | BTNU | Right Hit | Press BTNU when the ball reaches LED7 to return it to the left side. |
| 5 | LED | LED[7:0] | Ball Position | Displays the current ball position using an 8-bit one-hot LED pattern. |
| 6 | LED | LED[7:0] | Score Display | Displays both players' scores during the score display and waiting-for-serve states. |
| 7 | VGA Monitor | VGA Output | Game Display | Displays the Ping Pong game, including player names, scores, ball position, and game state. |
| 8 | VGA Monitor | VGA Output | Ball Animation | Shows smooth ball movement across the screen. |
| 9 | VGA Monitor | VGA Output | Game Over | Displays the game-over screen when either player reaches 9 points. |
| 10 | BTNC | BTNC | Restart | Press BTNC after GAME_OVER to restart the game. |

### Notes
- The system uses a 100 MHz FPGA clock.
- VGA resolution is 1280 × 720.
- The left player uses BTND, while the right player uses BTNU.
- The 8 LEDs display ball movement and player scores.
- The game ends when either player reaches 9 points.
- The VGA display and LED indicators operate together to show real-time game information.

</br><img width="1810" height="415" alt="1" src="https://github.com/user-attachments/assets/3682c37c-5299-40f7-8775-57ece05aea8a" />
<img width="1790" height="754" alt="2" src="https://github.com/user-attachments/assets/7d6b2a14-73b7-46bc-bdfc-096c9ac855cc" />
<img width="1161" height="602" alt="3" src="https://github.com/user-attachments/assets/e6bcc54f-595a-4d70-8623-1ddfa120af1f" />
<img width="1170" height="911" alt="4" src="https://github.com/user-attachments/assets/1d2e3c18-ab28-46f3-8650-2f2e079012b1" />
<img width="1024" height="963" alt="5" src="https://github.com/user-attachments/assets/98dff63f-63a0-4fa2-a0fc-666972b8d950" /></br>

## Expected Results

- Correct two-player Ping Pong game operation.
- Stable button input without false triggering.
- Smooth ball movement between both players.
- Accurate hit detection and automatic score calculation.
- Correct serving direction after each scoring event.
- LED display shows ball position and player scores.
- VGA displays real-time game information at 1280 × 720 resolution.
- Animated ball movement provides smooth visual transitions.
- Different game states are displayed using different text colors.
- The game automatically ends when either player reaches 9 points.
- Players can restart the game after GAME_OVER.
<img width="1920" height="1630" alt="vga_pingpong_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/b3c13058-ce24-48a3-afc8-ed4be0932b53" />
