# FPGA Ping-Pong Game

- Watch the demo video on YouTube: <!-- add video link -->

## 1. Project Requirements

- Design a two-player ping-pong game on a single FPGA board.
- Use 8 LEDs to represent the movement of the ping-pong ball.
- Support two-player interaction through independent hit buttons (BTND for the left player, BTNU for the right player).
- Control ball movement from LED0 to LED7 and LED7 to LED0.
- Detect early hits (fouls) and missed hits.
- Implement an FSM (Finite State Machine) to control game operation.
- Maintain individual scores for both players.
- Display the scores using 8 LEDs (4 bits per player).
- Allow players to start the game and serve the next round with the START button (BTNC); the next round does not serve automatically.
- End the game when either player reaches 9 points.
- Include clock division, button synchronization, and debouncing for stable operation.

## 2. System Analysis

### Module 1 - pingpong_ball

**1. Process 1 — Clock_Divider**
- Input: clk, rst
- Output: move_tick
- Generates a one-clock-wide move_tick pulse every MOVE_DIVIDER clock cycles. This signal controls the ball movement speed.

**2. Process 2 — Button_Synchronizer**
- Input: clk, rst, start_btn, left_hit, right_hit
- Output: start_sync, left_sync, right_sync
- Uses two-stage flip-flops to synchronize the asynchronous button inputs with the system clock, reducing metastability risk.

**3. Process 3 — Button_Debounce**
- Input: clk, rst, start_sync, left_sync, right_sync
- Output: start_hit_pulse, left_hit_pulse, right_hit_pulse
- Filters mechanical button bouncing by requiring the synchronized input to remain stable for DEBOUNCE_TIME clock cycles, and generates a one-clock-cycle pulse when a button press is detected. Holding a button does not retrigger the pulse.

**4. Instance — Game_Control (game_control)**
- Input: clk, rst, start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball
- Output: game_state, next_serve, left_score, right_score
- The game-control submodule described in Module 2 below.

**5. Process 4 — Ball_Movement**
- Input: clk, rst, game_state, next_serve, move_tick, start_hit_pulse
- Output: ball
- Controls the ball position according to the current game state. Shifts the ball from LED0 to LED7 during RIGHT_MOVE and from LED7 to LED0 during LEFT_MOVE on each move_tick. During SCORE_SHOW and WAIT_SERVE it sets the initial ball position according to the next server (LED0 for the left player, LED7 for the right player). At an endpoint the ball is held in place instead of shifting out, so the LEDs never show 00000000.

**6. Process 5 — LED_Output (combinational)**
- Input: game_state, ball, left_score, right_score
- Output: led
- Selects the LED display according to the current game state: LED0 in WAIT_START, the ball position during RIGHT_MOVE/LEFT_MOVE, and both players' scores (right score in the upper 4 bits, left score in the lower 4 bits) during SCORE_SHOW, WAIT_SERVE, and GAME_OVER.

### Module 2 - game_control

**1. Process 1 — FSM**
- Input: clk, rst, start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball, left_score_reg, right_score_reg
- Output: state, next_serve_reg
- Controls the overall game sequence using six states: WAIT_START, RIGHT_MOVE, LEFT_MOVE, SCORE_SHOW, WAIT_SERVE, and GAME_OVER. Detects valid hits, early-hit fouls, and missed balls, determines the next server (the scorer serves), and controls transitions between game states. After SCORE_SHOW, the game enters WAIT_SERVE and waits for the START button instead of serving automatically; pressing START during SCORE_SHOW has no effect.

- | State | Meaning |
  |---|---|
  | WAIT_START | Waiting for game start |
  | RIGHT_MOVE | Ball moves left to right |
  | LEFT_MOVE | Ball moves right to left |
  | SCORE_SHOW | Display player scores (1 s) |
  | WAIT_SERVE | Wait for START to serve |
  | GAME_OVER | Game finished |

**2. Process 2 — Score_Enable_Decode (combinational)**
- Input: state, left_hit_pulse, right_hit_pulse, move_tick, ball
- Output: score_left_en, score_right_en
- Decodes foul and missed-ball conditions, with the same priority as the FSM, to generate the score enable signals, so the score updates on the same clock edge that enters SCORE_SHOW.

- | Condition | Score |
  |---|---|
  | Left player hits too early | Right player +1 |
  | Right player misses | Left player +1 |
  | Right player hits too early | Left player +1 |
  | Left player misses | Right player +1 |

**3. Process 3 — Score_Counter**
- Input: clk, rst, score_left_en, score_right_en, state, start_hit_pulse
- Output: left_score_reg, right_score_reg
- Increments the corresponding player's score when a scoring event occurs, limits each score to 9, and resets both scores when START is pressed in GAME_OVER.

**4. Additional Logic — Output Decoder (combinational)**
- Input: state, left_score_reg, right_score_reg, next_serve_reg
- Output: game_state, left_score, right_score, next_serve
- Converts the internal FSM state into the 3-bit game_state output (WAIT_SERVE = "101"), converts the integer scores into 4-bit binary values, and outputs the next-server information.

### Timing Parameters

The system clock is 100 MHz (10 ns per cycle).

| Item | Calculation | Result |
|---|---|---|
| Ball step / hit window | MOVE_DIVIDER / 100 MHz = 50,000,000 / 100 MHz | 0.5 s |
| Debounce time | DEBOUNCE_TIME / 100 MHz = 1,000,000 / 100 MHz | 10 ms |
| Score display time | SCORE_DISPLAY_TIME / 100 MHz = 100,000,000 / 100 MHz | 1 s |
| Synchronizer delay | 2 clock cycles | 20 ns |
| Ball crossing (LED0 to LED7) | 7 steps x 0.5 s | 3.5 s |

Note: the move divider runs freely, so the first ball step after starting or serving can occur anywhere within the first 0.5 s.

## 3. Design Diagrams

<img width="1136" height="400" alt="1" src="https://github.com/user-attachments/assets/f29fd939-ee26-4ef6-b25c-5c5d031ddc7e" />
*Figure 1: Breakdown Structure — module hierarchy from top_pingpong_game to the internal processes.*

<img width="1340" height="600" alt="2" src="https://github.com/user-attachments/assets/921bdfe6-6027-419c-af84-a8871c079cb2" />
*Figure 2: AOV Diagram — action flow in code order; inputs are listed at the front of each block and arrows are outputs.*

<img width="1340" height="907" alt="5" src="https://github.com/user-attachments/assets/49203d89-b72a-4c77-a26b-cb590ee5414a" />
*Figure 3: Architectural Diagram — signal routing between pingpong_ball and the game_control submodule.*

<img width="1340" height="603" alt="3" src="https://github.com/user-attachments/assets/4762fa1a-5fbf-4841-94d0-8029515fdb77" />
*Figure 4: FSM State Diagram — each arrow is labelled with its transition condition.*

<img width="1407" height="643" alt="4" src="https://github.com/user-attachments/assets/524451bf-34b2-460c-aa2d-cc9d6659a620" />
*Figure 5: Predicted MSC Waveform — drawn from the code timing parameters, not a simulation screenshot.*

## 4. Project File Structure

| File Name | Type | Description |
|---|---|---|
| `top_pingpong_game.vhd` | VHDL Design | Synthesis top; a thin wrapper that instantiates pingpong_ball with the board ports. |
| `pingpong_ball.vhd` | VHDL Design | Main game module; clock divider, button synchronization and debouncing, ball movement, and LED output. |
| `game_control.vhd` | VHDL Design | Game-control submodule; FSM, score-enable decode, and score counter. |
| `tb_top_pingpong_game.vhd` | VHDL Testbench | Simulation top; event-driven stimulus verifying start, endpoint hits, fouls, misses, WAIT_SERVE (no auto-serve), and scoring. |
| `PPG.xdc` | XDC Constraints | Pin assignments for the clock, reset switch, START and hit buttons, and the 8 LEDs. |

## 5. Board Operation

| Step | Switch / Button | Operation | Description |
|:---:|:---:|---|---|
| 1 | SW7 | Reset | Set SW7 to LOW to reset the game (rst is active-low). |
| 2 | SW7 | Release Reset | Set SW7 to HIGH to run; LED0 lights up (WAIT_START). |
| 3 | BTNC | Start Game | Press BTNC to start; the ball moves from LED0 toward LED7. |
| 4 | BTNU | Right Hit | When the ball is at LED7, the right player presses BTNU to return it. |
| 5 | BTND | Left Hit | When the ball is at LED0, the left player presses BTND to return it. |
| 6 | LED | Score Display | After a foul or a miss, the LEDs show the score for 1 s (right score in LED7–LED4, left score in LED3–LED0). |
| 7 | BTNC | Serve | The game then waits in WAIT_SERVE with the score still displayed; press BTNC to serve the next round. |
| 8 | LED / BTNC | Game Over | When a player reaches 9 points, the final score is displayed; press BTNC to reset the scores and start a new game. |

### Note:
- Left board: BTND is used as the hit button.
- Right board: BTNU is used as the hit button.
- Both FPGA boards must share a common GND and DATA connection.
- Each board must be programmed with its corresponding configuration.

## 6. Expected Results

- The ball moves to one LED every 0.5 s between LED0 and LED7.
- The ball reverses direction after a successful endpoint hit.
- Early hits and missed balls are detected correctly, and the corresponding player's score increases.
- Both players' scores are displayed on the LEDs during SCORE_SHOW, WAIT_SERVE, and GAME_OVER.
- The system waits for the START button before the next serve instead of serving automatically.
- The game enters GAME_OVER when either player reaches 9 points.
- Pressing START after GAME_OVER resets both scores and starts a new game.
- Button synchronization and debouncing provide stable button operation.

</br><img width="1920" height="1280" alt="predicted visual simulation" src="https://github.com/user-attachments/assets/88bf4381-f0bc-4872-bbf0-c4c340fb0b99" />
*Figure 6: Predicted Visual Simulation — the expected LED appearance in each game phase, drawn from the code; not a board photo.*

