# FPGA 1V1 Pingpong Game Overview

- This project is a two-player Ping Pong game implemented using two EGO-XZ7 FPGA boards. Each board represents one player and controls 8 LEDs. The two boards communicate through a shared DATA line to exchange game information.
- The ball is represented by a moving LED, traveling across 16 LED positions from one side to the other. Players must press their hit buttons at the correct time to return the ball.
- Watch the demo video on YouTube: https://youtu.be/BA31DsvM6p4

## Game Operation Instructions

1. Reset the Game – Set the reset switch to activate (ON) the reset, then release (OFF) it to enter the waiting state.
2. Start the Game – Press the Start button (BTNC) to begin the game.
3. Watch the Ball – Follow the moving LED as it travels between the two FPGA boards.
4. Hit the Ball – Press your own Hit button when the ball reaches your side. Button BTND for the left-side player and BTNU for the right-side player.
5. Score Points – If a player misses the ball or hits too early, the opponent earns one point.
6. Next Round – After scoring, the game displays the updated score and prepares for the next round.
7. Win the Game – The first player to reach the score limit wins.

</br>**LED Position Mapping**
|FPGA Board |LED Positions |Logical Ball Position |
| --------- | ------------ | -------------------- |
|Left FPGA  |LED0 – LED7   |0 – 7                 |
|Right FPGA |LED0 – LED7   |8 – 15                |

## Module 1 - pingpong_game

**1. Process 1 – Button Synchronizer**
   - Input: start_btn, hit_btn, clk, rst
   - Output: start_sync, hit_sync
   - Synchronizes asynchronous button inputs with the system clock.
   - Uses two flip-flops to reduce metastability risks.
   - Provides stable synchronized signals for the debounce circuit.

**2. Process 2 – Button Debounce**
   - Input: start_sync, hit_sync
   - Output: start_pulse, hit_pulse
   - Filters mechanical bouncing from the start and hit buttons.
   - Uses counters to verify stable button signals.
   - Generates a single-clock pulse for each valid button press.
   - Provides clean input signals for communication control.

**3. Process 2 – Button Debounce**
   - Input: start_pulse, hit_pulse, tx_busy, tx_collision, game_state_reg, next_serve_reg
   - Output: request_command_reg, request_pending, tx_start_reg
   - Generates transmission requests according to button events.
   - Encodes game start and player hit commands.
   - Checks the current game state and serving player before accepting a start request.
   - Controls transmission timing according to the communication module status.
   - Retries pending requests when a communication collision occurs.

**4. Process 4 – Remote Event Detection**
   - Input: tx_done, rx_valid, rx_sender, rx_command
   - Output: game_start_pulse, left_hit_event, right_hit_event
   - Detects completed local data transmissions.
   - Receives and decodes remote START and HIT commands.
   - Identifies the sender and corresponding player.
   - Generates synchronized game start and player hit event pulses.
   - Transfers local and remote events to the game control module.

## Module 2 - data_transmit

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
   - Stores received bits into the RX frame register.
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

## Module 3 - game_control

**1. Process 1 – Clock Divider**
   - Input: clk, rst, state
   - Output: move_tick
   - Divides the system clock to generate periodic ball movement pulses.
   - Enables synchronized ball movement between two FPGA boards.
   - Resets the movement counter when the game is not in a movement state.
     
**2. Process 2 – Game FSM**
   - Inputs: start, left_hit, right_hit, move_tick
   - Outputs: ball, left_score_reg, right_score_reg, next_serve_reg, winner_reg, state
   - Controls the overall game sequence using a Finite State Machine (FSM).
   - Updates the ball position according to the movement direction.
   - Detects player hits and missed-hit timeout conditions.
   - Updates left and right player scores.
   - Controls serving sequence and score display timing.
   - Determines the winner when the score limit is reached.

**3. Process 3 – LED Control**
   - Inputs: ball, state, left_score_reg, right_score_reg, winner_reg
   - Output: led[7:0]
   - Displays the moving ball on the corresponding 8-bit LED array.
   - Displays the local player's score during the score display state.
   - Turns on all LEDs of the winning player's board when the game ends.
   - Selects the LED output according to the current FSM state and player side.
     
**4. Process 4 – State Display Logic**
   - Input: state
   - Output: game_state[2:0]
   - Converts the internal FSM state into a 3-bit binary state code.
   - Provides external state information for debugging and waveform observation.

**5. Other functions**
   - |Function / Logic   |Architecture Diagram Description                          |
     | ----------------- | -------------------------------------------------------- |
     |score_to_vector	 |Converts the integer score into a 4-bit binary value.     |
     |Output Assignment	 |Connects internal registers to external output ports.     |
     |FSM State Encoding |Defines the 3-bit binary encoding for each game state.    |
     |Parameter Check	 |Checks whether SCORE_LIMIT is within the supported range. |
