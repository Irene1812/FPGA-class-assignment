# FPGA 1V1 Pingpong Game Overview

- This project is a two-player Ping Pong game implemented using two EGO-XZ7 FPGA boards. Each board represents one player and controls 8 LEDs. The two boards communicate through a shared DATA line to exchange game information.
- The ball is represented by a moving LED, traveling across 16 LED positions from one side to the other. Players must press their hit buttons at the correct time to return the ball.
- Watch the demo video on YouTube: https://youtu.be/BA31DsvM6p4

## Game Operation Instructions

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

