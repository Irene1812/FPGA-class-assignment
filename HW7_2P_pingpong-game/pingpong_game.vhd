--------------------------------------------------------------------------------
-- pingpong_ball_game
-- Reset SW7
-- Game Start Button BTNC
-- Left Player BTND
-- Right Player BTNU
--------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pingpong_game is
    Generic (
        PLAYER_SIDE        : STD_LOGIC := '0';
        SCORE_DISPLAY_TIME : positive := 100000000;
        MOVE_DIVIDER       : positive := 50000000;
        HIT_TIME           : positive := 10000000;
        SCORE_LIMIT        : positive := 5;
        DEBOUNCE_TIME      : positive := 1000000;
        CLKS_PER_BIT       : positive := 1000
	);
    Port (
        clk           : in    STD_LOGIC;
        rst           : in    STD_LOGIC;

        start_btn     : in    STD_LOGIC;
        hit_btn       : in    STD_LOGIC;

        led           : out   STD_LOGIC_VECTOR(7 downto 0);
        DATA          : inout STD_LOGIC;

        ball_position : out integer range 0 to 15;
        left_score    : out integer range 0 to SCORE_LIMIT;
        right_score   : out integer range 0 to SCORE_LIMIT;

        next_serve    : out STD_LOGIC;
        game_state    : out STD_LOGIC_VECTOR(2 downto 0);
        winner        : out STD_LOGIC_VECTOR(1 downto 0)
    );
end pingpong_game;


architecture Behavioral of pingpong_game is

    constant CMD_START : STD_LOGIC_VECTOR(2 downto 0) := "001";
    constant CMD_HIT   : STD_LOGIC_VECTOR(2 downto 0) := "010";

    -- game_control state encoding (for start-button gating)
    constant ST_WAIT_START : STD_LOGIC_VECTOR(2 downto 0) := "000";
    constant ST_GAME_OVER  : STD_LOGIC_VECTOR(2 downto 0) := "110";
    constant ST_WAIT_SERVE : STD_LOGIC_VECTOR(2 downto 0) := "111";

    --------------------------------------------------
    -- Start Button Synchronizer / Debounce
    --------------------------------------------------

    signal start_meta : STD_LOGIC := '0';
    signal start_sync : STD_LOGIC := '0';
    signal start_stable : STD_LOGIC := '0';

    signal start_db_count :
        integer range 0 to DEBOUNCE_TIME-1 := 0;

    signal start_pulse : STD_LOGIC := '0';


    --------------------------------------------------
    -- Hit Button Synchronizer / Debounce
    --------------------------------------------------

    signal hit_meta : STD_LOGIC := '0';
    signal hit_sync : STD_LOGIC := '0';
    signal hit_stable : STD_LOGIC := '0';

    signal hit_db_count :
        integer range 0 to DEBOUNCE_TIME-1 := 0;

    signal hit_pulse : STD_LOGIC := '0';


    --------------------------------------------------
    -- TX Request
    --------------------------------------------------

    signal request_pending : STD_LOGIC := '0';

    signal request_command_reg :
        STD_LOGIC_VECTOR(2 downto 0) := "000";

    signal tx_start_reg : STD_LOGIC := '0';

    signal tx_command :
        STD_LOGIC_VECTOR(2 downto 0);

    signal tx_payload :
        STD_LOGIC_VECTOR(1 downto 0) := "00";

    signal tx_busy : STD_LOGIC := '0';
    signal tx_done : STD_LOGIC := '0';
    signal tx_collision : STD_LOGIC := '0';


    --------------------------------------------------
    -- RX Interface
    --------------------------------------------------

    signal rx_valid : STD_LOGIC := '0';
    signal rx_sender : STD_LOGIC := '0';

    signal rx_command :
        STD_LOGIC_VECTOR(2 downto 0);

    signal rx_payload :
        STD_LOGIC_VECTOR(1 downto 0);


    --------------------------------------------------
    -- Game Events
    --------------------------------------------------

    signal game_start_pulse : STD_LOGIC := '0';

    signal left_hit_event : STD_LOGIC := '0';
    signal right_hit_event : STD_LOGIC := '0';


    --------------------------------------------------
    -- Game Control Outputs
    --------------------------------------------------

    signal ball_position_reg :
        integer range 0 to 15 := 0;

    signal left_score_reg :
        integer range 0 to SCORE_LIMIT := 0;

    signal right_score_reg :
        integer range 0 to SCORE_LIMIT := 0;

    signal next_serve_reg : STD_LOGIC := '0';

    signal game_state_reg :
        STD_LOGIC_VECTOR(2 downto 0) := "000";

    signal winner_reg :
        STD_LOGIC_VECTOR(1 downto 0) := "00";

begin

    --------------------------------------------------
    -- Output Assignment
    --------------------------------------------------

    ball_position <= ball_position_reg;

    left_score <= left_score_reg;
    right_score <= right_score_reg;

    next_serve <= next_serve_reg;
    game_state <= game_state_reg;
    winner <= winner_reg;


    --------------------------------------------------
    -- Button Synchronizer
    -- Two flip-flops for each asynchronous button input.
    --------------------------------------------------

    Button_Synchronizer : process(clk, rst)
    begin

        if rst = '1' then

            start_meta <= '0';
            start_sync <= '0';

            hit_meta <= '0';
            hit_sync <= '0';

        elsif rising_edge(clk) then

            start_meta <= start_btn;
            start_sync <= start_meta;

            hit_meta <= hit_btn;
            hit_sync <= hit_meta;

        end if;

    end process;


    --------------------------------------------------
    -- Button Debounce
    -- Uses only the synchronized button signals and
    -- generates one pulse when a press becomes stable.
    --------------------------------------------------

    Button_Debounce : process(clk, rst)
    begin

        if rst = '1' then

            start_stable <= '0';
            start_db_count <= 0;
            start_pulse <= '0';

            hit_stable <= '0';
            hit_db_count <= 0;
            hit_pulse <= '0';

        elsif rising_edge(clk) then

            start_pulse <= '0';
            hit_pulse <= '0';


            --------------------------------------------------
            -- Start Button
            --------------------------------------------------

            if start_sync /= start_stable then

                if start_db_count = DEBOUNCE_TIME - 1 then

                    start_stable <= start_sync;
                    start_db_count <= 0;

                    if start_sync = '1' then
                        start_pulse <= '1';
                    end if;

                else

                    start_db_count <= start_db_count + 1;

                end if;

            else

                start_db_count <= 0;

            end if;


            --------------------------------------------------
            -- Hit Button
            --------------------------------------------------

            if hit_sync /= hit_stable then

                if hit_db_count = DEBOUNCE_TIME - 1 then

                    hit_stable <= hit_sync;
                    hit_db_count <= 0;

                    if hit_sync = '1' then
                        hit_pulse <= '1';
                    end if;

                else

                    hit_db_count <= hit_db_count + 1;

                end if;

            else

                hit_db_count <= 0;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- Communication Request
    --------------------------------------------------

    Communication_Request : process(clk, rst)
    begin

        if rst = '1' then

            request_pending <= '0';
            request_command_reg <= "000";
            tx_start_reg <= '0';

        elsif rising_edge(clk) then

            tx_start_reg <= '0';


            --------------------------------------------------
            -- Retry after collision
            --------------------------------------------------

            if tx_collision = '1' then

                request_pending <= '1';


            --------------------------------------------------
            -- Send pending packet
            --------------------------------------------------

            elsif request_pending = '1' and
                  tx_busy = '0' then

                tx_start_reg <= '1';
                request_pending <= '0';


            --------------------------------------------------
            -- Start request
            -- Only the player who serves next can press start:
            -- left at game start, then the scoring player
            -- after the score display (WAIT_SERVE).
            --------------------------------------------------

            elsif start_pulse = '1' and
                  PLAYER_SIDE = next_serve_reg and
                  (game_state_reg = ST_WAIT_START or
                   game_state_reg = ST_WAIT_SERVE or
                   game_state_reg = ST_GAME_OVER) and
                  request_pending = '0' and
                  tx_busy = '0' then

                request_command_reg <= CMD_START;
                request_pending <= '1';


            --------------------------------------------------
            -- Hit request
            --------------------------------------------------

            elsif hit_pulse = '1' and
                  request_pending = '0' and
                  tx_busy = '0' then

                request_command_reg <= CMD_HIT;
                request_pending <= '1';

            end if;

        end if;

    end process;


    tx_command <= request_command_reg;


    --------------------------------------------------
    -- Local / Remote Event Detection
    --------------------------------------------------

    Remote_Event_Detection : process(clk, rst)
    begin

        if rst = '1' then

            game_start_pulse <= '0';
            left_hit_event <= '0';
            right_hit_event <= '0';

        elsif rising_edge(clk) then

            game_start_pulse <= '0';

            left_hit_event <= '0';
            right_hit_event <= '0';


            --------------------------------------------------
            -- Local TX completed
            --------------------------------------------------

            if tx_done = '1' then

                if request_command_reg = CMD_START then

                    game_start_pulse <= '1';

                elsif request_command_reg = CMD_HIT then

                    if PLAYER_SIDE = '0' then
                        left_hit_event <= '1';
                    else
                        right_hit_event <= '1';
                    end if;

                end if;

            end if;


            --------------------------------------------------
            -- Remote packet received
            --------------------------------------------------

            if rx_valid = '1' and
               rx_sender /= PLAYER_SIDE then

                if rx_command = CMD_START then

                    game_start_pulse <= '1';

                elsif rx_command = CMD_HIT then

                    if rx_sender = '0' then
                        left_hit_event <= '1';
                    else
                        right_hit_event <= '1';
                    end if;

                end if;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- DATA Communication
    --------------------------------------------------

    Communication : entity work.data_transmit

        generic map (
            PLAYER_SIDE  => PLAYER_SIDE,
            CLKS_PER_BIT => CLKS_PER_BIT
        )

        port map (
            clk          => clk,
            rst          => rst,

            tx_start     => tx_start_reg,
            tx_command   => tx_command,
            tx_payload   => tx_payload,

            tx_busy      => tx_busy,
            tx_done      => tx_done,
            tx_collision => tx_collision,

            rx_valid     => rx_valid,
            rx_sender    => rx_sender,
            rx_command   => rx_command,
            rx_payload   => rx_payload,

            DATA         => DATA
        );


    --------------------------------------------------
    -- Game Control
    --------------------------------------------------

    Game_Control : entity work.game_control

        generic map (
            PLAYER_SIDE        => PLAYER_SIDE,
            MOVE_DIVIDER       => MOVE_DIVIDER,
            HIT_TIME           => HIT_TIME,
            SCORE_LIMIT        => SCORE_LIMIT,
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME
        )

        port map (
            clk           => clk,
            rst           => rst,

            start         => game_start_pulse,

            left_hit      => left_hit_event,
            right_hit     => right_hit_event,

            led           => led,

            ball_position => ball_position_reg,

            left_score    => left_score_reg,
            right_score   => right_score_reg,

            next_serve    => next_serve_reg,
            game_state    => game_state_reg,
            winner        => winner_reg
        );

end Behavioral;
