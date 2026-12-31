# FPGA 1V1 Ping-Pong Game

- Watch the demo video on YouTube: https://youtu.be/BA31DsvM6p4

## Project Requirements

- Implement a two-player Ping Pong Game using two EGO-XZ7 FPGA boards.
- Connect both FPGA boards through one DATA signal and common GND.
- Assign different player identities to each FPGA.
- Control ball movement, hit detection, and scoring.
- Use buttons to start the game and hit the ball.
- Display ball position, score, and winner using LEDs.
- Support communication between Left and Right FPGA boards.
- Implement game restart after a player wins.

## FPGA Configuration

|Configuration |Left FPGA         |Right FPGA          |
| ------------ | ---------------- | ------------------ |
|Top Module    |pingpong_left_top |	pingpong_right_top |
|PLAYER_SIDE   |'0'               |'1'                 |
|Player ID     |Player 0          |Player 1            |
|Ball Position |LED0–LED7         |LED0–LED7           |
|Hit Button    |Left Hit          |Right Hit           |
|DATA          |Shared DATA Bus   |Shared DATA Bus     |
|GND           |Common Ground     |Common Ground       |


## System Analysis

### pingpong_left_top/pingpong_right_top

**1. Left FPGA**
   - PLAYER_SIDE = '0'
   - Uses the left-side hit button.
   - Controls the left player events.

**2. Right FPGA**
   - PLAYER_SIDE = '1'
   - Uses the right-side hit button.
   - Controls the right player events.

### Top-Level Module - pingpong_top

**1. Module 1 - pingpong_game**
   - See [Module 1 - pingpong_game](#module-1---pingpong_game) for more details.

### Module 1 - pingpong_game

**1. Process 1 – Button Sync**
   - Input: start_btn, hit_btn, clk, rst
   - Output: start_meta, start_sync, hit_meta, hit_sync
   - Synchronizes asynchronous physical button inputs with the system clock.
   - Uses two flip-flops to reduce metastability risks.

**2. Process 2 – Button_Debounce**
   - Input: start_sync, hit_sync, clk, rst
   - Output: start_pulse, hit_pulse, start_stable, hit_stable
   - Eliminates mechanical button bouncing.
   - Detects stable button presses.
   - Generates one-clock-cycle pulses for each valid press.

**3. Process 3 – Communication_Request**
   - Input: start_pulse, hit_pulse, tx_busy, tx_collision, game_state_reg, next_serve_reg
   - Output: request_command_reg, request_pending, tx_start_reg
   - Generates communication requests for START and HIT commands.
   - Checks whether the player is allowed to start or serve.
   - Manages pending transmission requests.
   - Retries transmission when a collision is detected.

**4. Process 4 – Remote_Event_Detection**
   - Input: tx_done, request_command_reg, rx_valid, rx_sender, rx_command, PLAYER_SIDE
   - Output: game_start_pulse, left_hit_event, right_hit_event
   - Detects completed local transmissions and received remote packets.
   - Identifies the sender and command type.
   - Converts START and HIT commands into game control events.
   - Generates corresponding left and right hit signals.

### Module 2 - data_transmit

**1. Process 1 - DATA Bus Synchronization**
   - Input: DATA
   - Output: data_in
   - Synchronizes the asynchronous DATA bus input with the system clock using two flip-flops.
   - Reduces the risk of metastability.
   - Provides a stable synchronized signal (data_in) for communication processing.

**2. Process 2 - Data Transmission Control**
   - Input: tx_start、tx_command、tx_payload
   - Output: tx_busy、tx_done、tx_collision
   - Accepts transmission requests and generates TX frames.
   - Controls the open-drain DATA bus output.
   - Handles transmission timing and bit output.
   - Generates transmission completion (tx_done) and collision detection (tx_collision) signals.

**3. Process 3 - Communication State Machine**
   - Control Events: tx_begin、tx_bit_done、collision_detected、rx_sample
   - Output: FSM Control and Counting States
   - Controls the communication state transitions.
   - Manages TX and RX operations through five states: IDLE, TX_BITS, RX_START, RX_BITS and RX_STOP.
   - Controls the bit counter and bit index.
   - Handles transmission timing, reception timing, and bus arbitration.
   - Supports collision detection and reception when the right FPGA loses arbitration.

**4. Process 4 - Data Reception Control**
   - Input: data_in、rx_sample、rx_frame_valid
   - Output: rx_valid、rx_sender、rx_command、rx_payload
   - Samples incoming data bits from the DATA bus.
   - Stores received bits in the RX frame register.
   - Decodes the sender ID, command, and payload.
   - Validates the received frame using the Stop Bit.
   - Generates rx_valid to indicate successful reception.

**5. Other functions**
   - |Function / Logic           |Architecture Diagram Description                      |
     | ------------------------- | ---------------------------------------------------- |
     |Parameter Check	         |Verifies the communication clock parameters.          |
     |Open-drain DATA Bus        |Controls DATA bus driving and releasing.              |
     |Communication Event Decode |Generates combinational TX/RX control events.         |
     |Output Signals         	   |Connects internal registers to external output ports. |

### Module 3 - game_control

**1. Process 1 – Clock_Divider**
   - Input: clk, rst, state
   - Output: move_tick, move_counter
   - Generates a timing pulse to control ball movement speed.
   - Resets the movement counter when the FSM is not in a movement state.
   - Generates move_tick after reaching MOVE_DIVIDER.
     
**2. Process 2 – FSM**
   - Inputs: clk, rst, start, left_hit, right_hit, move_tick
   - Outputs: state, ball, left_score_reg, right_score_reg, next_serve_reg, winner_reg
   - Controls the overall game operation using an eight-state FSM.
   - Controls ball movement from position 0 to 15 and back.
   - Detects player hit inputs and missed hits.
   - Updates player scores.
   - Controls the next serving player.
   - Determines the winner and handles game restart.
   - FSM State Description
     |State	         |Code |Function                     |
     | ------------- | --- | --------------------------- |
     |WAIT_START	   |000  |Wait for game start          |
     |RIGHT_MOVE	   |001  |Move ball from 0 to 15       |
     |WAIT_RIGHT_HIT |010  |Wait for right player to hit |
     |LEFT_MOVE	   |011  |Move ball from 15 to 0       |
     |WAIT_LEFT_HIT  |100  |Wait for left player to hit  |
     |SCORE_SHOW     |101  |Display score                |
     |GAME_OVER      |110  |Display winner               |
     |WAIT_SERVE     |111  |Wait for next serve          |

**3. Process 3 – LED_Control**
   - Inputs: ball, state, left_score_reg, right_score_reg, winner_reg
   - Output: led[7:0]
   - Displays the moving ball on the local FPGA LEDs.
   - Displays the local player's score during score display.
   - Turns ON all eight LEDs when the local player wins.
   - Selects LED output according to PLAYER_SIDE.
     
**4. Process 4 – State Display Logic**
   - Input: state
   - Output: game_state[2:0]
   - Converts the internal FSM state into a 3-bit binary state code.
   - Provides external state information for debugging and monitoring.

**5. Other functions**
   - |Function / Logic   |Architecture Diagram Description                          |
     | ----------------- | -------------------------------------------------------- |
     |score_to_vector	 |Converts the integer score into a 4-bit binary value.     |
     |Output Assignment	 |Connects internal registers to external output ports.     |
     |FSM State Encoding |Defines the 3-bit binary encoding for each game state.    |
     |Parameter Check	 |Checks whether SCORE_LIMIT is within the supported range. |

## Board Operation

1. Reset the Game – Set the reset switch to activate (ON) the reset, then release (OFF) it to enter the waiting state.
2. Start the Game – Press the Start button (BTNC) to begin the game.
3. Watch the Ball – Follow the moving LED as it travels between the two FPGA boards.
4. Hit the Ball – Press your own Hit button when the ball reaches your side. Button BTND for the left-side player and BTNU for the right-side player.
5. Score Points – If a player misses the ball or hits too early, the opponent earns one point.
6. Next Round – After scoring, the game displays the updated score and prepares for the next round.
7. Win the Game – The first player to reach the score limit wins.

</br><img width="1639" height="522" alt="1" src="https://github.com/user-attachments/assets/7560b40c-7686-4e50-918e-373e3285baab" />
<img width="1716" height="808" alt="2" src="https://github.com/user-attachments/assets/7c6cc951-8c25-4e6e-a147-aebcf7df7b90" />
<img width="1564" height="758" alt="3" src="https://github.com/user-attachments/assets/8cd5307f-facc-4f5b-bef6-dc23694b5509" />
<img width="1199" height="902" alt="4" src="https://github.com/user-attachments/assets/c009ae4a-957e-4e11-bddf-fc80479f9c4e" />
<img width="1617" height="919" alt="5" src="https://github.com/user-attachments/assets/703e4fbe-c29a-4ae8-8910-05569ea26c7b" /></br>

## Expected Results

- Both FPGA boards operate as two different players.
- Left and Right players can start and play the game.
- Ball movement is displayed on each board's eight LEDs.
- Both boards exchange START and HIT commands.
- Hit detection determines whether the ball is successfully returned.
- Scores are updated when a player misses the ball.
- The winner is displayed when either player reaches five points.
- The game can restart after completion.
<img width="2400" height="2304" alt="two_fpga_pingpong_predicted_visual_simulation_en" src="https://github.com/user-attachments/assets/f9ed92a4-cc2d-482c-8d17-ef7a45e8b6d5" />

