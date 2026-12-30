# FPGA Ping-Pong Game

- Watch the demo video on YouTube:

## Project Requirements

- Design a two-player ping-pong game using an FPGA.
- Use 8 LEDs to represent the movement of the ping-pong ball.
- Support two-player interaction through independent hit buttons.
- Control ball movement from LED0 to LED7 and LED7 to LED0.
- Detect early hits and missed hits.
- Implement an FSM (Finite State Machine) to control game operation.
- Maintain individual scores for both players.
- Display the scores using 8 LEDs (4 bits per player).
- Allow players to start the game and serve the next round.
- End the game when either player reaches 9 points.
- Include clock division, button synchronization, and debouncing for stable operation.

## System Analysis

**<ins>Module 1 - pingpong_ball</ins>**

**1. Process 1 — Clock Divider**
   - Input: clk, rst
   - Output: move_tick
   - Generates a periodic move_tick signal by counting clock cycles. This signal controls the ball movement speed.

**2. Process 2 — Button Synchronizer**
   - Input: left_hit, right_hit, start_btn
   - Output: left_sync, right_sync, start_sync
   - Uses two-stage flip-flops to synchronize asynchronous button inputs with the system clock, reducing metastability risks.

**3. Process 3 — Button Debounce**
   - Input: left_sync, right_sync, start_sync
   - Output: left_hit_pulse, right_hit_pulse, start_hit_pulse
   - Filters mechanical button bouncing by requiring the synchronized input to remain stable for a specified number of clock cycles.
     Generates a one-clock-cycle pulse when a button press is detected.
     
**4. Process 4 — Ball Movement**
   - Input: game_state, move_tick, next_serve
   - Output: ball
   - Controls the ball position according to the current game state. Shifts the ball from LED0 to LED7 during RIGHT_MOVE and from LED7 to LED0 during LEFT_MOVE. Sets the initial ball position according to the next server during SCORE_SHOW and WAIT_SERVE.
   - Updates the initial ball position according to the next server.
    
**5. LED Output**
   - Input: game_state, ball, left_score, right_score
   - Output: led
   - Selects the LED display according to the current game state.
     Displays the ball position during gameplay and shows both players' scores during score display and game over states.


**<ins>Module 2 - game_control</ins>**

**1. Process 1 — FSM**
   - Input: start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output: state, next_serve_reg
   - Controls the overall game sequence using six states: WAIT_START, RIGHT_MOVE, LEFT_MOVE, SCORE_SHOW, WAIT_SERVE, and GAME_OVER. Detects valid hits and missed balls, determines the next server, and controls transitions between game states.
   - | State      | English                  |
     | ---------- | ------------------------ |
     | WAIT_START | Waiting for game start   |
     | RIGHT_MOVE | Ball moves left to right |
     | LEFT_MOVE  | Ball moves right to left |
     | SCORE_SHOW | Display player scores    |
     | WAIT_SERVE | Wait for the next serve  |
     | GAME_OVER  | Game finished            |

**2. Process 2 — Score Enable Decode**
   - Input: state, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output: score_left_en, score_right_en
   - Decodes player hit and missed-ball conditions to generate score enable signals.
   - Determines which player's score to increment based on the current game state.
   - | Condition                   | Score           |
     | --------------------------- | --------------- |
     | Left player hits too early  | Right player +1 |
     | Right player misses         | Left player +1  |
	 | Right player hits too early | Left player +1  |
     | Left player misses          | Right player +1 |
	
**3. Process 3 — Score Counter**
   - Input: score_left_en, score_right_en, start_hit_pulse, state, rst
   - Output: left_score_reg, right_score_reg
   - Increments the corresponding player's score when a scoring event occurs. Limits each score to 9 and resets both players' scores when a new game starts after GAME_OVER.

**4. Additional Logic — Output Decoder**
   - Input: state, left_score_reg, right_score_reg, next_serve_reg
   - Output: game_state, left_score, right_score, next_serve
   - Converts the internal FSM state into a 3-bit game state output, converts integer scores into 4-bit binary values, and outputs the next server information.

## Game Operation Instructions

**1. Hardware Configuration**
   - |FPGA Board |Function                      |Pin    |
     | --------- | ---------------------------- | ----- |
     |SW7	     |Reset                         |M15    |
     |SW6	     |Game Start / Next Serve       |H17    |
     |BTNL	     |Left Player Hit	            |R16    |
     |BTNR	     |Right Player Hit	            |T18    |
     |LED[7:0]   |Ball Position / Score Display |8 LEDs |

**2. How to Play**
   - |Step |Operation	 |Description                                                                                      |
     | --- | ----------- | ----------------------------------------------------------------------------------------------- |
     |1	   |Reset        |Set SW7 to HIGH to reset the game, then return it to LOW to start operating.                     | 
     |2	   |Start Game	 |Press SW6 to start the game. The ball begins moving from LED0 to LED7.                           |
     |3	   |Hit the Ball |When the ball reaches the player's side, press the corresponding hit button to return the ball.  |
     |4	   |Scoring	     |If a player misses the ball or presses the hit button too early, the opponent receives one point.|
     |5	   |Next Round   |After the score display period, press SW6 to start the next round.                               |
     |6	   |Game Over	 |The first player to reach 9 points wins. Press SW6 to reset the scores and start a new game.     |

**3. LED Display**
   - |Game State    |LED Display	     |Description                           |
     | ------------ | ------------------ | ------------------------------------ |
     |Gameplay      |LED0–LED7	         |Display the position whne ball moving |
     |Score Display	|LED[7:4] / LED[3:0] |Right score / Left score              |
     |Wait Serve	|LED[7:4] / LED[3:0] |Wait for the next round               |
     |Game Over	    |LED[7:4] / LED[3:0] |Display the final scores              |

</br><img width="1136" height="400" alt="1" src="https://github.com/user-attachments/assets/f29fd939-ee26-4ef6-b25c-5c5d031ddc7e" />
<img width="1340" height="907" alt="5" src="https://github.com/user-attachments/assets/49203d89-b72a-4c77-a26b-cb590ee5414a" />
<img width="1340" height="600" alt="2" src="https://github.com/user-attachments/assets/921bdfe6-6027-419c-af84-a8871c079cb2" />
<img width="1340" height="603" alt="3" src="https://github.com/user-attachments/assets/4762fa1a-5fbf-4841-94d0-8029515fdb77" />
<img width="1407" height="643" alt="4" src="https://github.com/user-attachments/assets/524451bf-34b2-460c-aa2d-cc9d6659a620" /></br>

## Expected Results

- The ball moves smoothly between LED0 and LED7.
- The ball reverses direction after a successful hit.
- Early hits and missed balls are detected correctly.
- The corresponding player's score increases automatically.
- Both players' scores are displayed on the LEDs.
- The system waits for the START button before the next serve.
- The game automatically enters GAME_OVER when either player reaches 9 points.
- Pressing START after GAME_OVER resets both scores and starts a new game.
- Button synchronization and debouncing provide stable button operation.
<img width="1920" height="1280" alt="3100bac4-a2e2-4e18-b764-9286fa5a744e" src="https://github.com/user-attachments/assets/88bf4381-f0bc-4872-bbf0-c4c340fb0b99" />

