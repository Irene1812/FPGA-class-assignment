library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_pingpong_game is
    Generic (
        MOVE_DIVIDER        : positive := 50000000;
        DEBOUNCE_TIME       : positive := 1000000;
        SCORE_DISPLAY_TIME  : positive := 100000000;
        BALL_DIAMETER_PIXELS : positive := 80
    );
    Port (
        clk       : in  STD_LOGIC;
        rst       : in  STD_LOGIC;   -- SW7, active-low
        start_btn : in  STD_LOGIC;   -- BTNC
        left_hit  : in  STD_LOGIC;   -- BTND
        right_hit : in  STD_LOGIC;   -- BTNU

        -- LED Output
        led       : out STD_LOGIC_VECTOR(7 downto 0);

        -- VGA Output (1280x720)
        hsync     : out STD_LOGIC;
        vsync     : out STD_LOGIC;
        red       : out STD_LOGIC_VECTOR(3 downto 0);
        green     : out STD_LOGIC_VECTOR(3 downto 0);
        blue      : out STD_LOGIC_VECTOR(3 downto 0)
    );
end top_pingpong_game;


architecture Behavioral of top_pingpong_game is

    --------------------------------------------------
    -- Game -> VGA interface signals
    --------------------------------------------------
    signal ball        : STD_LOGIC_VECTOR(7 downto 0);
    signal game_state  : STD_LOGIC_VECTOR(2 downto 0);
    signal next_serve  : STD_LOGIC;
    signal left_score  : STD_LOGIC_VECTOR(3 downto 0);
    signal right_score : STD_LOGIC_VECTOR(3 downto 0);

    -- Adapted signals for vga_pingpong_ball
    signal direction_right : STD_LOGIC;
    signal left_score_int  : integer range 0 to 9;
    signal right_score_int : integer range 0 to 9;

begin

    --------------------------------------------------
    -- Game core (LED version, logic unchanged)
    --------------------------------------------------
    Game : entity work.pingpong_game
        generic map (
            MOVE_DIVIDER       => MOVE_DIVIDER,
            DEBOUNCE_TIME      => DEBOUNCE_TIME,
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME
        )
        port map (
            clk             => clk,
            rst             => rst,
            start_btn       => start_btn,
            left_hit        => left_hit,
            right_hit       => right_hit,
            led             => led,

            ball_out        => ball,
            game_state_out  => game_state,
            next_serve_out  => next_serve,
            left_score_out  => left_score,
            right_score_out => right_score
        );


    Direction_Decode : process(game_state, next_serve)
    begin
        case game_state is
            when "000" | "001" =>   -- WAIT_START / RIGHT_MOVE
                direction_right <= '1';
            when "010" =>           -- LEFT_MOVE
                direction_right <= '0';
            when others =>          -- SCORE_SHOW / GAME_OVER
                direction_right <= not next_serve;
        end case;
    end process;


    left_score_int  <= to_integer(unsigned(left_score));
    right_score_int <= to_integer(unsigned(right_score));


    VGA_Display : entity work.vga_pingpong_game
        generic map (
            BALL_DIAMETER_PIXELS => BALL_DIAMETER_PIXELS
        )
        port map (
            clk             => clk,
            rst             => rst,

            ball            => ball,
            direction_right => direction_right,
            game_state      => game_state,

            left_score      => left_score_int,
            right_score     => right_score_int,

            hsync           => hsync,
            vsync           => vsync,
            red             => red,
            green           => green,
            blue            => blue
        );

end Behavioral;
