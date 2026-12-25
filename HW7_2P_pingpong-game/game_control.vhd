
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity game_control is

    Generic (
        PLAYER_SIDE       : STD_LOGIC := '0';
        MOVE_DIVIDER      : positive := 50000000;
        HIT_TIME          : positive := 10000000;
        SCORE_LIMIT       : positive := 5;
        SCORE_DISPLAY_TIME: positive := 100000000
    );

    Port (
        clk           : in  STD_LOGIC;
        rst           : in  STD_LOGIC;
        start         : in  STD_LOGIC;

        left_hit      : in  STD_LOGIC;
        right_hit     : in  STD_LOGIC;

        led           : out STD_LOGIC_VECTOR(7 downto 0);

        ball_position : out integer range 0 to 15;
        left_score    : out integer range 0 to SCORE_LIMIT;
        right_score   : out integer range 0 to SCORE_LIMIT;

        next_serve    : out STD_LOGIC;
        game_state    : out STD_LOGIC_VECTOR(2 downto 0);
        winner        : out STD_LOGIC_VECTOR(1 downto 0)
    );

end game_control;


architecture Behavioral of game_control is

    --------------------------------------------------
    -- FSM States
    --------------------------------------------------

    type state_type is (
        WAIT_START,
        RIGHT_MOVE,
        WAIT_RIGHT_HIT,
        LEFT_MOVE,
        WAIT_LEFT_HIT,
        SCORE_SHOW,
        WAIT_SERVE,
        GAME_OVER
    );

    signal state : state_type := WAIT_START;


    --------------------------------------------------
    -- Internal Registers
    --------------------------------------------------

    signal ball : integer range 0 to 15 := 0;

    signal left_score_reg :
        integer range 0 to SCORE_LIMIT := 0;

    signal right_score_reg :
        integer range 0 to SCORE_LIMIT := 0;

    signal next_serve_reg : STD_LOGIC := '0';

    signal move_counter :
        integer range 0 to MOVE_DIVIDER-1 := 0;

    signal move_tick : STD_LOGIC := '0';

    signal hit_counter :
        integer range 0 to HIT_TIME-1 := 0;

    signal score_show_counter :
        integer range 0 to SCORE_DISPLAY_TIME-1 := 0;

    signal winner_reg : STD_LOGIC_VECTOR(1 downto 0) := "00";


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


    --------------------------------------------------
    -- Integer to 4-bit Score
    --------------------------------------------------

    function score_to_vector(
        value : integer
    ) return STD_LOGIC_VECTOR is
    begin

        case value is
            when 0 => return "0000";
            when 1 => return "0001";
            when 2 => return "0010";
            when 3 => return "0011";
            when 4 => return "0100";
            when 5 => return "0101";
            when 6 => return "0110";
            when 7 => return "0111";
            when 8 => return "1000";
            when 9 => return "1001";
            when others => return "0000";
        end case;

    end function;


begin

    assert SCORE_LIMIT <= 9
        report "SCORE_LIMIT must be 9 or less"
        severity failure;


    --------------------------------------------------
    -- Output Assignment
    --------------------------------------------------

    ball_position <= ball;

    left_score <= left_score_reg;
    right_score <= right_score_reg;

    next_serve <= next_serve_reg;

    winner <= winner_reg;


    --------------------------------------------------
    -- Clock Divider
    --------------------------------------------------

    Clock_Divider : process(clk, rst)
    begin

        if rst = '1' then

            move_counter <= 0;
            move_tick <= '0';

        elsif rising_edge(clk) then

            move_tick <= '0';

            -- Hold the divider at 0 outside the move states so the
            -- first step after start/serve/a successful hit always
            -- takes a full MOVE_DIVIDER period on both boards.
            -- (The free-running divider otherwise leaves the two
            -- boards up to one step out of phase.)
            if state /= RIGHT_MOVE and state /= LEFT_MOVE then

                move_counter <= 0;

            elsif move_counter = MOVE_DIVIDER - 1 then

                move_counter <= 0;
                move_tick <= '1';

            else

                move_counter <= move_counter + 1;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- Game FSM
    --------------------------------------------------

    Game_FSM : process(clk, rst)
    begin

        if rst = '1' then

            state <= WAIT_START;

            ball <= 0;

            left_score_reg <= 0;
            right_score_reg <= 0;

            next_serve_reg <= '0';

            hit_counter <= 0;
            score_show_counter <= 0;

            winner_reg <= "00";

        elsif rising_edge(clk) then

            case state is

                --------------------------------------------------
                -- WAIT_START
                --------------------------------------------------

                when WAIT_START =>

                    ball <= 0;

                    hit_counter <= 0;
                    score_show_counter <= 0;

                    if start = '1' then
                        state <= RIGHT_MOVE;
                    end if;


                --------------------------------------------------
                -- RIGHT_MOVE
                -- Ball: 0 -> 15
                --------------------------------------------------

                when RIGHT_MOVE =>

                    hit_counter <= 0;
                    score_show_counter <= 0;

                    if left_hit = '1' then

                        if right_score_reg < SCORE_LIMIT then
                            right_score_reg <= right_score_reg + 1;
                        end if;

                        next_serve_reg <= '1';
                        state <= SCORE_SHOW;

                    elsif right_hit = '1' then

                        if left_score_reg < SCORE_LIMIT then
                            left_score_reg <= left_score_reg + 1;
                        end if;

                        next_serve_reg <= '0';
                        state <= SCORE_SHOW;

                    elsif move_tick = '1' then

                        if ball = 14 then

                            ball <= 15;
                            state <= WAIT_RIGHT_HIT;

                        else

                            ball <= ball + 1;

                        end if;

                    end if;


                --------------------------------------------------
                -- WAIT_RIGHT_HIT
                --------------------------------------------------

                when WAIT_RIGHT_HIT =>

                    score_show_counter <= 0;

                    if right_hit = '1' then

                        hit_counter <= 0;
                        state <= LEFT_MOVE;

                    elsif left_hit = '1' then

                        if right_score_reg < SCORE_LIMIT then
                            right_score_reg <= right_score_reg + 1;
                        end if;

                        next_serve_reg <= '1';
                        hit_counter <= 0;
                        state <= SCORE_SHOW;

                    elsif hit_counter = HIT_TIME - 1 then

                        if left_score_reg < SCORE_LIMIT then
                            left_score_reg <= left_score_reg + 1;
                        end if;

                        next_serve_reg <= '0';
                        hit_counter <= 0;
                        state <= SCORE_SHOW;

                    else

                        hit_counter <= hit_counter + 1;

                    end if;


                --------------------------------------------------
                -- LEFT_MOVE
                -- Ball: 15 -> 0
                --------------------------------------------------

                when LEFT_MOVE =>

                    hit_counter <= 0;
                    score_show_counter <= 0;

                    if left_hit = '1' then

                        if right_score_reg < SCORE_LIMIT then
                            right_score_reg <= right_score_reg + 1;
                        end if;

                        next_serve_reg <= '1';
                        state <= SCORE_SHOW;

                    elsif right_hit = '1' then

                        if left_score_reg < SCORE_LIMIT then
                            left_score_reg <= left_score_reg + 1;
                        end if;

                        next_serve_reg <= '0';
                        state <= SCORE_SHOW;

                    elsif move_tick = '1' then

                        if ball = 1 then

                            ball <= 0;
                            state <= WAIT_LEFT_HIT;

                        else

                            ball <= ball - 1;

                        end if;

                    end if;


                --------------------------------------------------
                -- WAIT_LEFT_HIT
                --------------------------------------------------

                when WAIT_LEFT_HIT =>

                    score_show_counter <= 0;

                    if left_hit = '1' then

                        hit_counter <= 0;
                        state <= RIGHT_MOVE;

                    elsif right_hit = '1' then

                        if left_score_reg < SCORE_LIMIT then
                            left_score_reg <= left_score_reg + 1;
                        end if;

                        next_serve_reg <= '0';
                        hit_counter <= 0;
                        state <= SCORE_SHOW;

                    elsif hit_counter = HIT_TIME - 1 then

                        if right_score_reg < SCORE_LIMIT then
                            right_score_reg <= right_score_reg + 1;
                        end if;

                        next_serve_reg <= '1';
                        hit_counter <= 0;
                        state <= SCORE_SHOW;

                    else

                        hit_counter <= hit_counter + 1;

                    end if;


                --------------------------------------------------
                -- SCORE_SHOW
                --------------------------------------------------

                when SCORE_SHOW =>

                    hit_counter <= 0;

                    if score_show_counter =
                       SCORE_DISPLAY_TIME - 1 then

                        score_show_counter <= 0;

                        if left_score_reg >= SCORE_LIMIT then

                            winner_reg <= "01";
                            state <= GAME_OVER;

                        elsif right_score_reg >= SCORE_LIMIT then

                            winner_reg <= "10";
                            state <= GAME_OVER;

                        else

                            -- Do not serve automatically.
                            -- Wait in WAIT_SERVE until the scoring
                            -- player presses the start button.
                            if next_serve_reg = '0' then
                                ball <= 0;
                            else
                                ball <= 15;
                            end if;

                            state <= WAIT_SERVE;

                        end if;

                    else

                        score_show_counter <=
                            score_show_counter + 1;

                    end if;


                --------------------------------------------------
                -- WAIT_SERVE
                -- Score stays on the LEDs. The scoring player
                -- presses start (BTNC) to serve.
                --------------------------------------------------

                when WAIT_SERVE =>

                    hit_counter <= 0;
                    score_show_counter <= 0;

                    if start = '1' then

                        if next_serve_reg = '0' then

                            ball <= 0;
                            state <= RIGHT_MOVE;

                        else

                            ball <= 15;
                            state <= LEFT_MOVE;

                        end if;

                    end if;


                --------------------------------------------------
                -- GAME_OVER
                --------------------------------------------------

				when GAME_OVER =>

					if start = '1' then

						state <= WAIT_START;

						ball <= 0;

						left_score_reg <= 0;
						right_score_reg <= 0;

						next_serve_reg <= '0';

						winner_reg <= "00";

						hit_counter <= 0;
						score_show_counter <= 0;

					end if;


                --------------------------------------------------
                -- Default
                --------------------------------------------------

                when others =>

                    state <= WAIT_START;

            end case;

        end if;

    end process;



    --------------------------------------------------
    -- LED Control
    --
    -- During movement:
    --   Display ball on local 8 LEDs.
    --
    -- During score:
    --   Display local player score.
    --
    -- Game Over:
    --   Winner's LEDs turn ON.
    --------------------------------------------------

    LED_Control : process(
        ball,
        state,
        left_score_reg,
        right_score_reg,
        winner_reg
    )
    begin

        led <= "00000000";

        case state is

            --------------------------------------------------
            -- Ball Movement
            --------------------------------------------------

            when RIGHT_MOVE | WAIT_RIGHT_HIT |
                 LEFT_MOVE | WAIT_LEFT_HIT =>

                if PLAYER_SIDE = '0' then

                    if ball <= 7 then
                        led(ball) <= '1';
                    end if;

                else

                    if ball >= 8 then
                        led(ball - 8) <= '1';
                    end if;

                end if;


            --------------------------------------------------
            -- Score Display
            --------------------------------------------------

            when SCORE_SHOW | WAIT_SERVE =>

                if PLAYER_SIDE = '0' then

                    led <= "0000" &
                           score_to_vector(left_score_reg);

                else

                    led <= "0000" &
                           score_to_vector(right_score_reg);

                end if;


            --------------------------------------------------
            -- Game Over
            --------------------------------------------------

            when GAME_OVER =>

                if winner_reg = "01" then

                    if PLAYER_SIDE = '0' then
                        led <= "11111111";
                    end if;

                elsif winner_reg = "10" then

                    if PLAYER_SIDE = '1' then
                        led <= "11111111";
                    end if;

                end if;


            when others =>

                led <= "00000000";

        end case;

    end process;




    --------------------------------------------------
    -- State Display
    --------------------------------------------------

    with state select

        game_state <=
            ST_WAIT_START when WAIT_START,
            ST_RIGHT_MOVE when RIGHT_MOVE,
            ST_WAIT_RIGHT when WAIT_RIGHT_HIT,
            ST_LEFT_MOVE when LEFT_MOVE,
            ST_WAIT_LEFT when WAIT_LEFT_HIT,
            ST_SCORE_SHOW when SCORE_SHOW,
            ST_GAME_OVER when GAME_OVER,
            ST_WAIT_SERVE when WAIT_SERVE,
            "111" when others;

end Behavioral;
