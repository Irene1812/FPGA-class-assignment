
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_pingpong_game is
end tb_pingpong_game;


architecture Behavioral of tb_pingpong_game is

    --------------------------------------------------
    -- Clock / Reset
    --------------------------------------------------

    signal clk : STD_LOGIC := '0';
    signal rst : STD_LOGIC := '0';

    constant CLK_PERIOD : time := 10 ns;


    --------------------------------------------------
    -- Left FPGA Inputs
    --------------------------------------------------

    signal left_start_btn : STD_LOGIC := '0';
    signal left_hit_btn   : STD_LOGIC := '0';


    --------------------------------------------------
    -- Right FPGA Inputs
    --------------------------------------------------

    signal right_start_btn : STD_LOGIC := '0';
    signal right_hit_btn   : STD_LOGIC := '0';


    --------------------------------------------------
    -- Shared DATA Bus
    --------------------------------------------------

    signal DATA_BUS : STD_LOGIC := 'H';


    --------------------------------------------------
    -- Left FPGA Outputs
    --------------------------------------------------

    signal left_led : STD_LOGIC_VECTOR(7 downto 0);

    signal left_ball_position : integer range 0 to 15;

    signal left_score : integer range 0 to 5;
    signal left_right_score : integer range 0 to 5;

    signal left_next_serve : STD_LOGIC;

    signal left_game_state : STD_LOGIC_VECTOR(2 downto 0);

    signal left_winner : STD_LOGIC_VECTOR(1 downto 0);


    --------------------------------------------------
    -- Right FPGA Outputs
    --------------------------------------------------

    signal right_led : STD_LOGIC_VECTOR(7 downto 0);

    signal right_ball_position : integer range 0 to 15;

    signal right_left_score : integer range 0 to 5;
    signal right_score : integer range 0 to 5;

    signal right_next_serve : STD_LOGIC;

    signal right_game_state : STD_LOGIC_VECTOR(2 downto 0);

    signal right_winner : STD_LOGIC_VECTOR(1 downto 0);


    --------------------------------------------------
    -- Testbench Parameters
    --------------------------------------------------

    constant MOVE_DIVIDER_TB : positive := 100;
    constant HIT_TIME_TB : positive := 1000;
    constant SCORE_LIMIT_TB : positive := 5;

    constant SCORE_DISPLAY_TIME_TB : positive := 20;

    constant DEBOUNCE_TIME_TB : positive := 3;
    constant CLKS_PER_BIT_TB : positive := 8;

    constant BUTTON_HOLD_TIME : time := 200 ns;

    constant TIMEOUT_CYCLES : positive := 20000;


    --------------------------------------------------
    -- FSM State Encoding
    --------------------------------------------------

    constant ST_WAIT_START : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_RIGHT_MOVE : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant ST_WAIT_RIGHT : STD_LOGIC_VECTOR(2 downto 0) := "010";
    constant ST_LEFT_MOVE  : STD_LOGIC_VECTOR(2 downto 0) := "011";
    constant ST_WAIT_LEFT  : STD_LOGIC_VECTOR(2 downto 0) := "100";
    constant ST_SCORE_SHOW : STD_LOGIC_VECTOR(2 downto 0) := "101";
    constant ST_GAME_OVER  : STD_LOGIC_VECTOR(2 downto 0) := "110";
    constant ST_WAIT_SERVE : STD_LOGIC_VECTOR(2 downto 0) := "111";


begin

    --------------------------------------------------
    -- DATA Bus Pull-up
    --------------------------------------------------

    DATA_BUS <= 'H';


    --------------------------------------------------
    -- Clock Generator
    --------------------------------------------------

    clk <= not clk after CLK_PERIOD / 2;


    --------------------------------------------------
    -- LEFT FPGA
    --------------------------------------------------

    LEFT_FPGA : entity work.pingpong_game

        generic map (
            PLAYER_SIDE        => '0',
            MOVE_DIVIDER       => MOVE_DIVIDER_TB,
            HIT_TIME           => HIT_TIME_TB,
            SCORE_LIMIT        => SCORE_LIMIT_TB,
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME_TB,
            DEBOUNCE_TIME      => DEBOUNCE_TIME_TB,
            CLKS_PER_BIT       => CLKS_PER_BIT_TB
        )

        port map (
            clk           => clk,
            rst           => rst,

            start_btn     => left_start_btn,
            hit_btn       => left_hit_btn,

            led           => left_led,
            DATA          => DATA_BUS,

            ball_position => left_ball_position,

            left_score    => left_score,
            right_score   => left_right_score,

            next_serve    => left_next_serve,
            game_state    => left_game_state,
            winner        => left_winner
        );


    --------------------------------------------------
    -- RIGHT FPGA
    --------------------------------------------------

    RIGHT_FPGA : entity work.pingpong_game

        generic map (
            PLAYER_SIDE        => '1',
            MOVE_DIVIDER       => MOVE_DIVIDER_TB,
            HIT_TIME           => HIT_TIME_TB,
            SCORE_LIMIT        => SCORE_LIMIT_TB,
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME_TB,
            DEBOUNCE_TIME      => DEBOUNCE_TIME_TB,
            CLKS_PER_BIT       => CLKS_PER_BIT_TB
        )

        port map (
            clk           => clk,
            rst           => rst,

            start_btn     => right_start_btn,
            hit_btn       => right_hit_btn,

            led           => right_led,
            DATA          => DATA_BUS,

            ball_position => right_ball_position,

            left_score    => right_left_score,
            right_score   => right_score,

            next_serve    => right_next_serve,
            game_state    => right_game_state,
            winner        => right_winner
        );


    --------------------------------------------------
    -- Test Process
    --------------------------------------------------

    Test_Process : process

        --------------------------------------------------
        -- Reset System
        --------------------------------------------------

        procedure reset_system is
        begin

            rst <= '1';

            left_start_btn <= '0';
            right_start_btn <= '0';

            left_hit_btn <= '0';
            right_hit_btn <= '0';

            wait for 100 ns;

            rst <= '0';

            wait for 100 ns;

        end procedure;


        --------------------------------------------------
        -- Press Start Button
        --------------------------------------------------

        procedure press_start is
        begin

            left_start_btn <= '1';

            wait for BUTTON_HOLD_TIME;

            left_start_btn <= '0';

            wait for BUTTON_HOLD_TIME;

        end procedure;


        --------------------------------------------------
        -- Press Right Start Button
        --------------------------------------------------

        procedure press_right_start is
        begin

            right_start_btn <= '1';

            wait for BUTTON_HOLD_TIME;

            right_start_btn <= '0';

            wait for BUTTON_HOLD_TIME;

        end procedure;


        --------------------------------------------------
        -- Press Left Hit Button
        --------------------------------------------------

        procedure press_left is
        begin

            left_hit_btn <= '1';

            wait for BUTTON_HOLD_TIME;

            left_hit_btn <= '0';

            wait for BUTTON_HOLD_TIME;

        end procedure;


        --------------------------------------------------
        -- Press Right Hit Button
        --------------------------------------------------

        procedure press_right is
        begin

            right_hit_btn <= '1';

            wait for BUTTON_HOLD_TIME;

            right_hit_btn <= '0';

            wait for BUTTON_HOLD_TIME;

        end procedure;


        --------------------------------------------------
        -- Wait Both FPGA States
        --------------------------------------------------

        procedure wait_both_state(
            constant expected_state : in STD_LOGIC_VECTOR(2 downto 0);
            constant test_name : in STRING
        ) is

            variable timeout_count : integer := 0;

        begin

            while (
                left_game_state /= expected_state or
                right_game_state /= expected_state
            ) and timeout_count < TIMEOUT_CYCLES loop

                wait until rising_edge(clk);

                timeout_count := timeout_count + 1;

            end loop;

            wait for 1 ns;

            assert
                left_game_state = expected_state and
                right_game_state = expected_state

                report "STATE TIMEOUT: " & test_name
                severity failure;

        end procedure;


        --------------------------------------------------
        -- Wait Both FPGA Scores
        --------------------------------------------------

        procedure wait_scores(
            constant expected_left : in integer;
            constant expected_right : in integer;
            constant test_name : in STRING
        ) is

            variable timeout_count : integer := 0;

        begin

            while (
                left_score /= expected_left or
                left_right_score /= expected_right or
                right_left_score /= expected_left or
                right_score /= expected_right
            ) and timeout_count < TIMEOUT_CYCLES loop

                wait until rising_edge(clk);

                timeout_count := timeout_count + 1;

            end loop;

            wait for 1 ns;

            assert
                left_score = expected_left and
                left_right_score = expected_right and
                right_left_score = expected_left and
                right_score = expected_right

                report "SCORE ERROR: " & test_name
                severity failure;

        end procedure;


        --------------------------------------------------
        -- Check Next Serve
        --------------------------------------------------

        procedure check_next_serve(
            constant expected_serve : in STD_LOGIC;
            constant test_name : in STRING
        ) is
        begin

            wait for 1 ns;

            assert
                left_next_serve = expected_serve and
                right_next_serve = expected_serve

                report "NEXT SERVE ERROR: " & test_name
                severity failure;

        end procedure;


        --------------------------------------------------
        -- Check Ball Position Synchronization
        --------------------------------------------------

        procedure check_ball_position(
            constant test_name : in STRING
        ) is
        begin

            wait for 1 ns;

            assert
                left_ball_position = right_ball_position

                report "BALL POSITION MISMATCH: " & test_name
                severity failure;

        end procedure;


    begin

        --------------------------------------------------
        -- TEST 1 : RESET
        --------------------------------------------------

        report "================================"
            severity note;

        report "TEST 1 : RESET"
            severity note;

        reset_system;

        assert
            left_game_state = ST_WAIT_START and
            right_game_state = ST_WAIT_START

            report "RESET STATE ERROR"
            severity failure;

        assert
            left_score = 0 and
            left_right_score = 0 and
            right_left_score = 0 and
            right_score = 0

            report "RESET SCORE ERROR"
            severity failure;

        report "RESET PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 2 : START GAME
        --------------------------------------------------

        report "TEST 2 : START GAME"
            severity note;

        press_start;

        wait_both_state(
            ST_RIGHT_MOVE,
            "Start communication"
        );

        check_next_serve(
            '0',
            "Initial left serve"
        );

        report "GAME STARTED"
            severity note;


        --------------------------------------------------
        -- TEST 3 : RIGHT SUCCESSFUL HIT
        --------------------------------------------------

        report "TEST 3 : RIGHT SUCCESSFUL HIT"
            severity note;

        wait_both_state(
            ST_WAIT_RIGHT,
            "Ball reaches right endpoint"
        );

        check_ball_position(
            "Right endpoint"
        );

        assert
            left_ball_position = 15

            report "BALL DID NOT REACH RIGHT ENDPOINT"
            severity failure;

        press_right;

        wait_both_state(
            ST_LEFT_MOVE,
            "Right hit communication"
        );

        check_next_serve(
            '0',
            "Right successful hit"
        );

        report "RIGHT HIT PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 4 : LEFT SUCCESSFUL HIT
        --------------------------------------------------

        report "TEST 4 : LEFT SUCCESSFUL HIT"
            severity note;

        wait_both_state(
            ST_WAIT_LEFT,
            "Ball reaches left endpoint"
        );

        assert
            left_ball_position = 0

            report "BALL DID NOT REACH LEFT ENDPOINT"
            severity failure;

        press_left;

        wait_both_state(
            ST_RIGHT_MOVE,
            "Left hit communication"
        );

        check_next_serve(
            '0',
            "Left successful hit"
        );

        report "LEFT HIT PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 5 : SIX SUCCESSFUL RALLIES
        --------------------------------------------------

        report "TEST 5 : SIX SUCCESSFUL RALLIES"
            severity note;

        for i in 1 to 6 loop

            --------------------------------------------------
            -- Right Player
            --------------------------------------------------

            report "RALLY " & integer'image(i) &
                   " : RIGHT PLAYER"
                severity note;

            wait_both_state(
                ST_WAIT_RIGHT,
                "Right endpoint"
            );

            press_right;

            wait_both_state(
                ST_LEFT_MOVE,
                "Right successful hit"
            );


            --------------------------------------------------
            -- Left Player
            --------------------------------------------------

            report "RALLY " & integer'image(i) &
                   " : LEFT PLAYER"
                severity note;

            wait_both_state(
                ST_WAIT_LEFT,
                "Left endpoint"
            );

            press_left;

            wait_both_state(
                ST_RIGHT_MOVE,
                "Left successful hit"
            );

            check_ball_position(
                "Rally " & integer'image(i)
            );

        end loop;

        report "SIX SUCCESSFUL RALLIES PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 6 : SUCCESSFUL RALLY SCORE
        --------------------------------------------------

        report "TEST 6 : SUCCESSFUL RALLY SCORE"
            severity note;

        wait_scores(
            0,
            0,
            "Successful rallies must not score"
        );

        assert
            left_winner = "00" and
            right_winner = "00"

            report "UNEXPECTED WINNER"
            severity failure;

        report "SUCCESSFUL RALLY SCORE PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 7 : LEFT EARLY HIT
        --------------------------------------------------

        report "TEST 7 : LEFT EARLY HIT"
            severity note;

        reset_system;

        press_start;

        wait_both_state(
            ST_RIGHT_MOVE,
            "Start before left early hit"
        );

        -- Left hits before the ball reaches Right.
        press_left;

        wait_scores(
            0,
            1,
            "Right score after left early hit"
        );

        check_next_serve(
            '1',
            "Left early hit"
        );

        -- No automatic serve: wait in WAIT_SERVE.
        wait_both_state(
            ST_WAIT_SERVE,
            "Wait serve after left early hit"
        );

        wait for 2 us;

        assert
            left_game_state = ST_WAIT_SERVE and
            right_game_state = ST_WAIT_SERVE
            report "AUTO SERVE AFTER SCORE SHOW"
            severity failure;

        -- Left did not score: left start must be ignored.
        press_start;

        wait for 1 us;

        assert
            left_game_state = ST_WAIT_SERVE and
            right_game_state = ST_WAIT_SERVE
            report "WRONG PLAYER START ACCEPTED"
            severity failure;

        -- Scoring player (right) presses start to serve.
        press_right_start;

        wait_both_state(
            ST_LEFT_MOVE,
            "Next serve after left early hit"
        );

        report "LEFT EARLY HIT PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 8 : RIGHT EARLY HIT
        --------------------------------------------------

        report "TEST 8 : RIGHT EARLY HIT"
            severity note;

        -- Right hits before the ball reaches Left.
        press_right;

        wait_scores(
            1,
            1,
            "Left score after right early hit"
        );

        check_next_serve(
            '0',
            "Right early hit"
        );

        wait_both_state(
            ST_WAIT_SERVE,
            "Wait serve after right early hit"
        );

        press_start;

        wait_both_state(
            ST_RIGHT_MOVE,
            "Next serve after right early hit"
        );

        report "RIGHT EARLY HIT PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 9 : RIGHT PLAYER MISS
        --------------------------------------------------

        report "TEST 9 : RIGHT PLAYER MISS"
            severity note;

        reset_system;

        press_start;

        wait_both_state(
            ST_WAIT_RIGHT,
            "Ball reaches right endpoint"
        );

        -- No right hit.
        -- Wait for HIT_TIME timeout.

        wait_scores(
            1,
            0,
            "Left score after right miss"
        );

        check_next_serve(
            '0',
            "Right player miss"
        );

        wait_both_state(
            ST_WAIT_SERVE,
            "Wait serve after right miss"
        );

        press_start;

        wait_both_state(
            ST_RIGHT_MOVE,
            "Next serve after right miss"
        );

        report "RIGHT PLAYER MISS PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 10 : LEFT PLAYER MISS
        --------------------------------------------------

        report "TEST 10 : LEFT PLAYER MISS"
            severity note;

        -- Right successfully hits the ball.
        wait_both_state(
            ST_WAIT_RIGHT,
            "Ball reaches right endpoint"
        );

        press_right;

        wait_both_state(
            ST_WAIT_LEFT,
            "Ball reaches left endpoint"
        );

        -- No left hit.
        -- Wait for HIT_TIME timeout.

        wait_scores(
            1,
            1,
            "Right score after left miss"
        );

        check_next_serve(
            '1',
            "Left player miss"
        );

        wait_both_state(
            ST_WAIT_SERVE,
            "Wait serve after left miss"
        );

        press_right_start;

        wait_both_state(
            ST_LEFT_MOVE,
            "Next serve after left miss"
        );

        report "LEFT PLAYER MISS PASSED"
            severity note;


        --------------------------------------------------
        -- TEST 11 : FINAL SCORE CHECK
        --------------------------------------------------

        report "TEST 11 : FINAL SCORE CHECK"
            severity note;

        assert
            left_score = right_left_score and
            left_right_score = right_score

            report "LEFT / RIGHT SCORE MISMATCH"
            severity failure;

        assert
            left_game_state = right_game_state

            report "LEFT / RIGHT STATE MISMATCH"
            severity failure;

        assert
            left_next_serve = right_next_serve

            report "LEFT / RIGHT NEXT SERVE MISMATCH"
            severity failure;

        report "FINAL SCORE CHECK PASSED"
            severity note;


        --------------------------------------------------
        -- SIMULATION FINISHED
        --------------------------------------------------

        report "================================"
            severity note;

        report "ALL TESTS PASSED"
            severity note;

        report "SIMULATION FINISHED"
            severity note;

        wait;

    end process;

end Behavioral;
