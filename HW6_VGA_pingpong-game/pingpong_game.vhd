library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pingpong_game is
    Generic (
        MOVE_DIVIDER       : positive := 50000000;
        DEBOUNCE_TIME      : positive := 1000000;
        SCORE_DISPLAY_TIME : positive := 100000000
    );
    Port (
        clk       : in  STD_LOGIC;
        rst       : in  STD_LOGIC;
        start_btn : in  STD_LOGIC;
        left_hit  : in  STD_LOGIC;
        right_hit : in  STD_LOGIC;

        -- LED Output
        led       : out STD_LOGIC_VECTOR(7 downto 0);

        -- Taps for VGA display (read-only)
        ball_out        : out STD_LOGIC_VECTOR(7 downto 0);
        game_state_out  : out STD_LOGIC_VECTOR(2 downto 0);
        next_serve_out  : out STD_LOGIC;
        left_score_out  : out STD_LOGIC_VECTOR(3 downto 0);
        right_score_out : out STD_LOGIC_VECTOR(3 downto 0)
    );
end pingpong_game;


architecture Behavioral of pingpong_game is

    --------------------------------------------------
    -- Ball Position
    --------------------------------------------------
    signal ball : STD_LOGIC_VECTOR(7 downto 0)
                 := "00000001";

    --------------------------------------------------
    -- Clock Divider
    --------------------------------------------------
    signal move_counter :
        integer range 0 to MOVE_DIVIDER-1 := 0;

    signal move_tick : STD_LOGIC := '0';

    --------------------------------------------------
    -- Button Synchronizer
    --------------------------------------------------
    signal left_meta  : STD_LOGIC := '0';
    signal left_sync  : STD_LOGIC := '0';

    signal right_meta : STD_LOGIC := '0';
    signal right_sync : STD_LOGIC := '0';

    signal start_meta : STD_LOGIC := '0';
    signal start_sync : STD_LOGIC := '0';

    --------------------------------------------------
    -- Button Debounce
    --------------------------------------------------
    signal left_stable  : STD_LOGIC := '0';
    signal right_stable : STD_LOGIC := '0';
    signal start_stable : STD_LOGIC := '0';

    signal left_db_count :
        integer range 0 to DEBOUNCE_TIME-1 := 0;

    signal right_db_count :
        integer range 0 to DEBOUNCE_TIME-1 := 0;

    signal start_db_count :
        integer range 0 to DEBOUNCE_TIME-1 := 0;

    signal left_hit_pulse  : STD_LOGIC := '0';
    signal right_hit_pulse : STD_LOGIC := '0';
    signal start_hit_pulse : STD_LOGIC := '0';

    --------------------------------------------------
    -- Game Control Interface
    -- game_state: "000" WAIT_START, "001" RIGHT_MOVE,
    -- "010" LEFT_MOVE, "011" SCORE_SHOW, "100" GAME_OVER
    --------------------------------------------------
    signal game_state  : STD_LOGIC_VECTOR(2 downto 0);
    signal next_serve  : STD_LOGIC := '0';
    signal left_score  : STD_LOGIC_VECTOR(3 downto 0);
    signal right_score : STD_LOGIC_VECTOR(3 downto 0);

begin

    --------------------------------------------------
    -- Process 1: Clock Divider
    --------------------------------------------------
    Clock_Divider : process(clk, rst)
    begin

        if rst = '0' then

            move_counter <= 0;
            move_tick <= '0';

        elsif rising_edge(clk) then

            move_tick <= '0';

            if move_counter = MOVE_DIVIDER-1 then

                move_counter <= 0;
                move_tick <= '1';

            else

                move_counter <= move_counter + 1;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- Process 2: Button Synchronizer
    -- Two flip-flops per button bring the asynchronous
    -- button inputs into the clk domain.
    --------------------------------------------------
    Button_Synchronizer : process(clk, rst)
    begin

        if rst = '0' then

            left_meta  <= '0';
            left_sync  <= '0';

            right_meta <= '0';
            right_sync <= '0';

            start_meta <= '0';
            start_sync <= '0';

        elsif rising_edge(clk) then

            left_meta  <= left_hit;
            left_sync  <= left_meta;

            right_meta <= right_hit;
            right_sync <= right_meta;

            start_meta <= start_btn;
            start_sync <= start_meta;

        end if;

    end process;


    --------------------------------------------------
    -- Process 3: Button Debounce
    -- A synchronized input must stay different from the
    -- stable value for DEBOUNCE_TIME cycles before it is
    -- accepted; accepting a '1' produces a one-cycle pulse.
    --------------------------------------------------
    Button_Debounce : process(clk, rst)
    begin

        if rst = '0' then

            left_stable  <= '0';
            right_stable <= '0';
            start_stable <= '0';

            left_db_count  <= 0;
            right_db_count <= 0;
            start_db_count <= 0;

            left_hit_pulse  <= '0';
            right_hit_pulse <= '0';
            start_hit_pulse <= '0';

        elsif rising_edge(clk) then

            -- Default pulses
            left_hit_pulse  <= '0';
            right_hit_pulse <= '0';
            start_hit_pulse <= '0';

            -- Left button debounce
            if left_sync /= left_stable then

                if left_db_count = DEBOUNCE_TIME-1 then

                    left_stable   <= left_sync;
                    left_db_count <= 0;

                    if left_sync = '1' then
                        left_hit_pulse <= '1';
                    end if;

                else

                    left_db_count <= left_db_count + 1;

                end if;

            else

                left_db_count <= 0;

            end if;

            -- Right button debounce
            if right_sync /= right_stable then

                if right_db_count = DEBOUNCE_TIME-1 then

                    right_stable   <= right_sync;
                    right_db_count <= 0;

                    if right_sync = '1' then
                        right_hit_pulse <= '1';
                    end if;

                else

                    right_db_count <= right_db_count + 1;

                end if;

            else

                right_db_count <= 0;

            end if;

            -- Start button debounce
            if start_sync /= start_stable then

                if start_db_count = DEBOUNCE_TIME-1 then

                    start_stable   <= start_sync;
                    start_db_count <= 0;

                    if start_sync = '1' then
                        start_hit_pulse <= '1';
                    end if;

                else

                    start_db_count <= start_db_count + 1;

                end if;

            else

                start_db_count <= 0;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- Game Control Submodule (FSM + Score Counter)
    --------------------------------------------------
    Game_Control : entity work.game_control
        generic map (
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME
        )
        port map (
            clk             => clk,
            rst             => rst,

            start_hit_pulse => start_hit_pulse,
            left_hit_pulse  => left_hit_pulse,
            right_hit_pulse => right_hit_pulse,
            move_tick       => move_tick,
            ball            => ball,

            game_state      => game_state,
            next_serve      => next_serve,
            left_score      => left_score,
            right_score     => right_score
        );


    --------------------------------------------------
    -- Process 4: Ball Movement
    --------------------------------------------------
    Ball_Movement : process(clk, rst)
    begin

        if rst = '0' then

            ball <= "00000001";

        elsif rising_edge(clk) then

            case game_state is

                -- WAIT_START
                when "000" =>
                    ball <= "00000001";

                -- RIGHT_MOVE: LED0 -> LED7
                -- At LED7 the ball stays put: shifting
                -- would make ball = "00000000" for the
                -- cycle where the FSM enters SCORE_SHOW
                -- (miss) or LEFT_MOVE (hit + tick).
                when "001" =>
                    if move_tick = '1' and ball(7) = '0' then
                        ball <= ball(6 downto 0) & '0';
                    end if;

                -- LEFT_MOVE: LED7 -> LED0
                -- Same endpoint guard at LED0.
                when "010" =>
                    if move_tick = '1' and ball(0) = '0' then
                        ball <= '0' & ball(7 downto 1);
                    end if;

                -- SCORE_SHOW / WAIT_SERVE: ball sits at
                -- the scorer's serve position
                when "011" | "101" =>
                    if next_serve = '0' then
                        ball <= "00000001";
                    else
                        ball <= "10000000";
                    end if;

                -- GAME_OVER
                when "100" =>
                    if start_hit_pulse = '1' then
                        ball <= "00000001";
                    end if;

                when others =>
                    ball <= "00000001";

            end case;

        end if;

    end process;


    --------------------------------------------------
    -- Process 5: LED Output
    --------------------------------------------------
    LED_Output : process(game_state, ball, left_score, right_score)
    begin

        case game_state is

            -- WAIT_START
            when "000" =>
                led <= "00000001";

            -- RIGHT_MOVE / LEFT_MOVE
            when "001" | "010" =>
                led <= ball;

            -- SCORE_SHOW / WAIT_SERVE / GAME_OVER
            -- LED[7:4] = Right score, LED[3:0] = Left score
            when "011" | "101" | "100" =>
                led <= right_score & left_score;

            when others =>
                led <= "00000001";

        end case;

    end process;


    --------------------------------------------------
    -- VGA Taps (concurrent assignments only)
    --------------------------------------------------
    ball_out        <= ball;
    game_state_out  <= game_state;
    next_serve_out  <= next_serve;
    left_score_out  <= left_score;
    right_score_out <= right_score;

end Behavioral;
