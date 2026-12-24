library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

--------------------------------------------------
-- game_control
-- Submodule of pingpong_ball: game FSM + score counter.
-- rst is active-low (rst = '0' resets), same as the top.
-- game_state encoding:
--   "000" = WAIT_START   "001" = RIGHT_MOVE
--   "010" = LEFT_MOVE    "011" = SCORE_SHOW
--   "100" = GAME_OVER    "101" = WAIT_SERVE
--------------------------------------------------
entity game_control is
    Generic (
        SCORE_DISPLAY_TIME : positive := 100000000
    );
    Port (
        clk             : in  STD_LOGIC;
        rst             : in  STD_LOGIC;

        start_hit_pulse : in  STD_LOGIC;
        left_hit_pulse  : in  STD_LOGIC;
        right_hit_pulse : in  STD_LOGIC;
        move_tick       : in  STD_LOGIC;
        ball            : in  STD_LOGIC_VECTOR(7 downto 0);

        game_state      : out STD_LOGIC_VECTOR(2 downto 0);
        next_serve      : out STD_LOGIC;
        left_score      : out STD_LOGIC_VECTOR(3 downto 0);
        right_score     : out STD_LOGIC_VECTOR(3 downto 0)
    );
end game_control;


architecture Behavioral of game_control is

    --------------------------------------------------
    -- FSM States
    --------------------------------------------------
    type state_type is (
        WAIT_START,
        RIGHT_MOVE,
        LEFT_MOVE,
        SCORE_SHOW,
        GAME_OVER,
        WAIT_SERVE
    );

    signal state : state_type := WAIT_START;

    --------------------------------------------------
    -- Score Control
    --------------------------------------------------
    signal score_left_en  : STD_LOGIC := '0';
    signal score_right_en : STD_LOGIC := '0';

    signal left_score_reg  : integer range 0 to 9 := 0;
    signal right_score_reg : integer range 0 to 9 := 0;

    --------------------------------------------------
    -- Score Display Timer
    --------------------------------------------------
    signal score_display_counter :
        integer range 0 to SCORE_DISPLAY_TIME-1 := 0;

    --------------------------------------------------
    -- Next Serve
    -- '0' = Left player serves from LED0
    -- '1' = Right player serves from LED7
    --------------------------------------------------
    signal next_serve_reg : STD_LOGIC := '0';

    --------------------------------------------------
    -- Function: Integer to 4-bit Binary
    --------------------------------------------------
    function to_binary4(value : integer)
        return STD_LOGIC_VECTOR is
        variable result : STD_LOGIC_VECTOR(3 downto 0);
        variable temp   : integer;
    begin
        temp := value;
        for i in 0 to 3 loop
            if (temp mod 2) = 1 then
                result(i) := '1';
            else
                result(i) := '0';
            end if;
            temp := temp / 2;
        end loop;
        return result;
    end function;

begin

    --------------------------------------------------
    -- Process 1: FSM
    --------------------------------------------------
    FSM : process(clk, rst)
    begin

        if rst = '0' then

            state <= WAIT_START;


            score_display_counter <= 0;

            next_serve_reg <= '0';

        elsif rising_edge(clk) then


            case state is

                --------------------------------------
				-- Wait for Game Start
				--------------------------------------
				when WAIT_START =>

					if start_hit_pulse = '1' then
						state <= RIGHT_MOVE;
					end if;
					
				
				--------------------------------------
                -- Left player serves
                -- LED0 -> LED7
                --------------------------------------
                when RIGHT_MOVE =>

                    -- Left player presses too early
                    if left_hit_pulse = '1' then

                        next_serve_reg <= '1';

                        score_display_counter <= 0;
                        state <= SCORE_SHOW;


                    -- Right player successfully hits
                    elsif right_hit_pulse = '1'
                          and ball(7) = '1' then

                        state <= LEFT_MOVE;


                    -- Right player misses
                    elsif move_tick = '1'
                          and ball(7) = '1' then

                        next_serve_reg <= '0';

                        score_display_counter <= 0;
                        state <= SCORE_SHOW;

                    end if;


                --------------------------------------
                -- Right player serves
                -- LED7 -> LED0
                --------------------------------------
                when LEFT_MOVE =>

                    -- Right player presses too early
                    if right_hit_pulse = '1' then

                        next_serve_reg <= '0';

                        score_display_counter <= 0;
                        state <= SCORE_SHOW;


                    -- Left player successfully hits
                    elsif left_hit_pulse = '1'
                          and ball(0) = '1' then

                        state <= RIGHT_MOVE;


                    -- Left player misses
                    elsif move_tick = '1'
                          and ball(0) = '1' then

                        next_serve_reg <= '1';

                        score_display_counter <= 0;
                        state <= SCORE_SHOW;

                    end if;


                --------------------------------------
                -- Score Display
                --------------------------------------
                when SCORE_SHOW =>

                    if score_display_counter =
                       SCORE_DISPLAY_TIME-1 then

                        score_display_counter <= 0;

                        if left_score_reg = 9 or right_score_reg = 9 then

                            state <= GAME_OVER;

                        else

                            -- Do not serve automatically:
                            -- wait for START to be pressed
                            state <= WAIT_SERVE;

                        end if;

                    else

                        score_display_counter <=
                            score_display_counter + 1;

                    end if;


                --------------------------------------
                -- Wait for Serve
                -- Score stays on the LEDs. The scorer
                -- presses START to serve; a press during
                -- SCORE_SHOW has no effect.
                --------------------------------------
                when WAIT_SERVE =>

                    if start_hit_pulse = '1' then

                        -- Scorer serves next round
                        if next_serve_reg = '0' then
                            state <= RIGHT_MOVE;
                        else
                            state <= LEFT_MOVE;
                        end if;

                    end if;


                --------------------------------------
                -- Game Over
                --------------------------------------
                when GAME_OVER =>

                        if start_hit_pulse = '1' then

							next_serve_reg <= '0';
							state <= RIGHT_MOVE;

						end if;

            end case;

        end if;

    end process;



    --------------------------------------------------
    -- Score Enable Decode (combinational)
    -- Same conditions and priority as the FSM scoring
    -- branches, but decoded combinationally so the
    -- score increments on the same clock edge that
    -- enters SCORE_SHOW. (Registered enables made the
    -- LED show the old score, or 00000000 at 0:0, for
    -- one cycle.)
    --------------------------------------------------
    Score_Enable_Decode : process(
        state, left_hit_pulse, right_hit_pulse,
        move_tick, ball
    )
    begin

        score_left_en  <= '0';
        score_right_en <= '0';

        case state is

            when RIGHT_MOVE =>

                if left_hit_pulse = '1' then
                    score_right_en <= '1';
                elsif move_tick = '1' and ball(7) = '1'
                      and right_hit_pulse = '0' then
                    score_left_en <= '1';
                end if;

            when LEFT_MOVE =>

                if right_hit_pulse = '1' then
                    score_left_en <= '1';
                elsif move_tick = '1' and ball(0) = '1'
                      and left_hit_pulse = '0' then
                    score_right_en <= '1';
                end if;

            when others =>
                null;

        end case;

    end process Score_Enable_Decode;

    --------------------------------------------------
    -- Process 2: Score Counter
    --------------------------------------------------
    Score_Counter : process(clk, rst)
    begin

        if rst = '0' then

            left_score_reg <= 0;
            right_score_reg <= 0;

        elsif rising_edge(clk) then
		
			if state = GAME_OVER and start_hit_pulse = '1' then

				left_score_reg <= 0;
				right_score_reg <= 0;

			else

				-- Left player score
				if score_left_en = '1' then

					if left_score_reg < 9 then
						left_score_reg <= left_score_reg + 1;
					end if;

				end if;

				-- Right player score
				if score_right_en = '1' then

					if right_score_reg < 9 then
						right_score_reg <= right_score_reg + 1;
					end if;

				end if;

			end if;
			

        end if;

    end process;


    --------------------------------------------------
    -- Outputs
    --------------------------------------------------
    game_state <=
        "000" when state = WAIT_START else
        "001" when state = RIGHT_MOVE else
        "010" when state = LEFT_MOVE  else
        "011" when state = SCORE_SHOW else
        "101" when state = WAIT_SERVE else
        "100";

    next_serve  <= next_serve_reg;
    left_score  <= to_binary4(left_score_reg);
    right_score <= to_binary4(right_score_reg);

end Behavioral;
