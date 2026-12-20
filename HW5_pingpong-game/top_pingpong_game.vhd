library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_pingpong_game is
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
        led       : out STD_LOGIC_VECTOR(7 downto 0)
    );
end top_pingpong_game;


architecture Behavioral of top_pingpong_game is
begin

    PingPong_Ball : entity work.pingpong_ball
        generic map (
            MOVE_DIVIDER       => MOVE_DIVIDER,
            DEBOUNCE_TIME      => DEBOUNCE_TIME,
            SCORE_DISPLAY_TIME => SCORE_DISPLAY_TIME
        )
        port map (
            clk       => clk,
            rst       => rst,
            start_btn => start_btn,
            left_hit  => left_hit,
            right_hit => right_hit,
            led       => led
        );

end Behavioral;
