# FPGA Pingpong Game Overview

- The ball moves one space every 0.5 seconds;
  pressing the button too early counts as a foul;
  missing a catch awards a point to the opponent;
  the player who scored serves the next ball;
  the score is displayed for 1 second;
  the first to reach 9 points wins.
- 球每 0.5 秒移動一格、提早按犯規、漏接對方得分、得分者下一球發球、計分顯示 1 秒、先到 9 分結束。
- Watch the demo video on YouTube:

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

<img width="1136" height="400" alt="1" src="https://github.com/user-attachments/assets/f29fd939-ee26-4ef6-b25c-5c5d031ddc7e" /></br>

## Top Module - pingpong_ball

**1. Process 1 — Clock Divider**
   - Input：clk, rst
   - Output：move_tick
   - Generates a periodic move_tick signal by counting clock cycles. This signal controls the ball movement speed.
   - 透過計算時脈週期產生固定間隔的 move_tick 訊號，用來控制乒乓球的移動速度。

**2. Process 2 — Button Synchronizer**
   - Input：left_hit, right_hit, start_btn
   - Output：left_sync, right_sync, start_sync
   - Uses two-stage flip-flops to synchronize asynchronous button inputs with the system clock, reducing metastability risks.
   - 使用兩級正反器將非同步的按鈕輸入訊號同步至系統時脈，以降低亞穩態（Metastability）發生的風險。

**3. Process 3 — Button Debounce）**
   - Input：left_sync, right_sync, start_sync
   - Output：left_hit_pulse, right_hit_pulse, start_hit_pulse
   - Filters mechanical button bouncing by requiring the synchronized input to remain stable for a specified number of clock cycles.
     Generates a one-clock-cycle pulse when a button press is detected.
   - 透過計數器確認同步後的按鈕訊號是否持續穩定一段時間，以消除機械按鈕的彈跳現象。當偵測到有效按鈕按下時，產生一個時脈週期的脈衝訊號。
     
**4. Process 4 — Ball Movement**
   - Input：game_state, move_tick, next_serve
   - Output：ball
   - Controls the ball position according to the current game state. Shifts the ball from LED0 to LED7 during RIGHT_MOVE and from LED7 to LED0 during LEFT_MOVE. Sets the initial ball position according to the next server during SCORE_SHOW and WAIT_SERVE.
     Updates the initial ball position according to the next server.
   - 根據目前的遊戲狀態控制乒乓球的位置。在 RIGHT_MOVE 狀態下，球由 LED0 向 LED7 移動；在 LEFT_MOVE 狀態下，球由 LED7 向 LED0 移動。在 SCORE_SHOW 及 WAIT_SERVE 狀態下，則依照下一回合的發球方設定球的初始位置。
    
**5. LED Output**
   - Input：game_state, ball, left_score, right_score
   - Output：led
   - Selects the LED display according to the current game state.
     Displays the ball position during gameplay and shows both players' scores during score display and game over states.
   - 依照目前的遊戲狀態選擇 LED 顯示內容。遊戲進行時顯示乒乓球的位置；分數顯示及遊戲結束時，顯示左右雙方的分數。
   
## Submodule - game_control

**1. Process 1 — FSM**
   - Input：start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output：state, next_serve_reg
   - Controls the overall game sequence using six states: WAIT_START, RIGHT_MOVE, LEFT_MOVE, SCORE_SHOW, WAIT_SERVE, and GAME_OVER. Detects valid hits and missed balls, determines the next server, and controls transitions between game states.
   - 使用六個狀態控制整體遊戲流程，包括等待遊戲開始、球向右移動、球向左移動、分數顯示、等待發球及遊戲結束。根據玩家的擊球與漏接情況進行狀態轉換，並決定下一回合的發球方。

   - | State      | English                  |
     | ---------- | ------------------------ |
     | WAIT_START | Waiting for game start   |
     | RIGHT_MOVE | Ball moves left to right |
     | LEFT_MOVE  | Ball moves right to left |
     | SCORE_SHOW | Display player scores    |
     | WAIT_SERVE | Wait for the next serve  |
     | GAME_OVER  | Game finished            |

**2. Process 2 — Score Enable Decode**
   - Input：state, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output：score_left_en, score_right_en
   - Decodes player hit and missed-ball conditions to generate score enable signals.
     Determines which player's score to increment based on the current game state.
   - 根據目前的遊戲狀態及玩家擊球、漏接球的情況，判斷應該增加哪一方的分數，並產生對應的分數更新使能訊號。

   - | Condition                   | Score           |
     | --------------------------- | --------------- |
     | Left player hits too early  | Right player +1 |
     | Right player misses         | Left player +1  |
	 | Right player hits too early | Left player +1  |
     | Left player misses          | Right player +1 |
	
**3. Process 3 — Score Counter**
   - Input：score_left_en, score_right_en, start_hit_pulse, state, rst
   - Output：left_score_reg, right_score_reg
   - Increments the corresponding player's score when a scoring event occurs. Limits each score to 9 and resets both players' scores when a new game starts after GAME_OVER.
   - 當發生得分事件時，將對應玩家的分數加 1。每位玩家的分數最高限制為 9 分，並在 GAME_OVER 狀態下按下 START 重新開始遊戲時，將雙方分數歸零。

**4. Additional Logic — Output Decoder**
   - Input：state, left_score_reg, right_score_reg, next_serve_reg
   - Output：game_state, left_score, right_score, next_serve
   - Converts the internal FSM state into a 3-bit game state output,
     converts integer scores into 4-bit binary values, and outputs the next server information.
   - 將內部 FSM 狀態轉換為 3-bit 的遊戲狀態輸出，將整數分數轉換為 4-bit 二進位數值，並輸出下一回合的發球方資訊。

</br><img width="1340" height="907" alt="5" src="https://github.com/user-attachments/assets/49203d89-b72a-4c77-a26b-cb590ee5414a" />
<img width="1340" height="600" alt="2" src="https://github.com/user-attachments/assets/921bdfe6-6027-419c-af84-a8871c079cb2" />
<img width="1340" height="603" alt="3" src="https://github.com/user-attachments/assets/4762fa1a-5fbf-4841-94d0-8029515fdb77" />
<img width="1407" height="643" alt="4" src="https://github.com/user-attachments/assets/524451bf-34b2-460c-aa2d-cc9d6659a620" /></br>
