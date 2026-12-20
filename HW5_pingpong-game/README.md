# FPGA Pingpong Game Overview

- The ball moves one space every 0.5 seconds;
  pressing the button too early counts as a foul;
  missing a catch awards a point to the opponent;
  the player who scored serves the next ball;
  the score is displayed for 1 second;
  the first to reach 9 points wins.
- 球每 0.5 秒移動一格、提早按犯規、漏接對方得分、得分者下一球發球、計分顯示 1 秒、先到 9 分結束。
- Watch the demo video on YouTube:

<img width="1340" height="389" alt="5-1" src="https://github.com/user-attachments/assets/1e71d4d0-4fd5-41fa-a88b-c3a3b35554b2" /></br>

### Top Module - pingpong_ball

**1. Process 1 — Clock Divider（時脈除頻器）**
   - Input：clk, rst
   - Output：move_tick
   - Generates a periodic move_tick signal by counting clock cycles. This signal controls the ball movement speed.
   - 透過計算時脈週期產生固定間隔的 move_tick 訊號，用來控制乒乓球的移動速度。

**2. Process 2 — Button Synchronizer（按鈕同步器）**
   - Input：left_hit, right_hit, start_btn
   - Output：left_sync, right_sync, start_sync
   - Uses two-stage flip-flops to synchronize asynchronous button inputs with the system clock, reducing metastability risks.
   - 使用兩級正反器將非同步的按鈕輸入訊號同步至系統時脈，以降低亞穩態（Metastability）發生的風險。

**3. Process 3 — Button Debounce（按鈕去彈跳電路）**
   - Input：left_sync, right_sync, start_sync
   - Output：left_hit_pulse, right_hit_pulse, start_hit_pulse
   - Filters mechanical button bouncing by requiring the synchronized input to remain stable for a specified number of clock cycles.
     Generates a one-clock-cycle pulse when a button press is detected.
   - 透過計數器確認同步後的按鈕訊號是否持續穩定一段時間，以消除機械按鈕的彈跳現象。當偵測到有效按鈕按下時，產生一個時脈週期的脈衝訊號。
     
**4. Process 4 — Ball Movement（乒乓球移動控制器）**
   - Input：game_state, move_tick, next_serve, start_hit_pulse
   - Output：ball
   - Controls the ball position according to the current game state.
     Shifts the ball from LED0 to LED7 during RIGHT_MOVE, and from LED7 to LED0 during LEFT_MOVE.
     Updates the initial ball position according to the next server.
   - 根據目前的遊戲狀態控制乒乓球的位置。在 RIGHT_MOVE 狀態下，球由 LED0 向 LED7 移動；在 LEFT_MOVE 狀態下，
     球由 LED7 向 LED0 移動。並依照下一回合的發球方設定球的初始位置。
    
**5. LED Output（LED 顯示控制器）**
   - Input：game_state, ball, left_score, right_score
   - Output：led
   - Selects the LED display according to the current game state.
     Displays the ball position during gameplay and shows both players' scores during score display and game over states.
   - 依照目前的遊戲狀態選擇 LED 顯示內容。遊戲進行時顯示乒乓球的位置；分數顯示及遊戲結束時，顯示左右雙方的分數。
   
### Submodule - game_control

**1. Process 1 — FSM（有限狀態機控制器）**
   - Input：start_hit_pulse, left_hit_pulse, right_hit_pulse, move_tick, ball
   - Output：state, next_serve_reg
   - Controls the overall game flow using five states: WAIT_START, RIGHT_MOVE, LEFT_MOVE, SCORE_SHOW, and GAME_OVER.
     Detects player hits and missed balls, determines the next server, and manages game transitions.
   - 使用五個狀態控制整體遊戲流程，包括等待開始、球向右移動、球向左移動、分數顯示及遊戲結束。
     根據玩家的擊球或漏接情況進行狀態轉換，並決定下一回合的發球方。

   - | State      | English                  | 繁體中文      |
     | ---------- | ------------------------ | -----------   |
     | WAIT_START | Waiting for game start   | 等待遊戲開始   |
     | RIGHT_MOVE | Ball moves left to right | 球由左向右移動 |
     | LEFT_MOVE  | Ball moves right to left | 球由右向左移動 |
     | SCORE_SHOW | Display player scores    | 顯示雙方分數   |
     | GAME_OVER  | Game finished            | 遊戲結束      |

**2. Process 2 — Score Enable Decode（分數更新條件判斷）**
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
	
**3. Process 3 — Score Counter（分數計數器）**
   - Input：score_left_en, score_right_en, start_hit_pulse, state, rst
   - Output：left_score_reg, right_score_reg
   - Updates the left and right players' scores according to the score enable signals.
     Each player's score increases by one when a point is awarded. Reset both scores when a new game starts after GAME_OVER.
   - 根據分數更新使能訊號分別累加左右雙方的分數。當其中一方得分時，對應的分數增加 1 分；當遊戲結束後重新開始時，雙方分數歸零。

**4. Additional Logic — Output Decoder（輸出解碼器）**
   - Input：state, left_score_reg, right_score_reg, next_serve_reg
   - Output：game_state, left_score, right_score, next_serve
   - Converts the internal FSM state into a 3-bit game state output,
     converts integer scores into 4-bit binary values, and outputs the next server information.
   - 將內部 FSM 狀態轉換為 3-bit 的遊戲狀態輸出，將整數分數轉換為 4-bit 二進位數值，並輸出下一回合的發球方資訊。

</br><img width="1340" height="880" alt="5" src="https://github.com/user-attachments/assets/a64a61c9-26c4-462a-ae7f-a7950980ebce" />
<img width="1340" height="605" alt="2" src="https://github.com/user-attachments/assets/24648894-e837-4729-bf3f-6874aec3ae66" />
<img width="1340" height="613" alt="3" src="https://github.com/user-attachments/assets/ee7cecab-7519-46de-acca-bf46e9ddd4c1" />
<img width="1340" height="654" alt="4" src="https://github.com/user-attachments/assets/ab1189ca-6f54-4b15-b047-07d96e2a6588" /></br>
