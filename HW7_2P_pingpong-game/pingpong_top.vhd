library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pingpong_top is
    Generic (
        PLAYER_SIDE : STD_LOGIC := '0'  -- Left board: '0', Right board: '1'
    );
    Port (
        clk       : in    STD_LOGIC;
        rst       : in    STD_LOGIC;
        start_btn : in    STD_LOGIC;
        hit_btn   : in    STD_LOGIC;
        led       : out   STD_LOGIC_VECTOR(7 downto 0);
        DATA      : inout STD_LOGIC
    );
end pingpong_top;

architecture Behavioral of pingpong_top is
begin
    Game : entity work.pingpong_game
        generic map (
            PLAYER_SIDE        => PLAYER_SIDE,
            SCORE_DISPLAY_TIME => 100000000,
            MOVE_DIVIDER       => 50000000,
            HIT_TIME           => 50000000,  -- 0.5 s hit window (was 0.1 s)
            SCORE_LIMIT        => 5,
            DEBOUNCE_TIME      => 1000000,
            CLKS_PER_BIT       => 1000
        )
        port map (
            clk           => clk,
            rst           => rst,
            start_btn     => start_btn,
            hit_btn       => hit_btn,
            led           => led,
            DATA          => DATA,
            ball_position => open,
            left_score    => open,
            right_score   => open,
            next_serve    => open,
            game_state    => open,
            winner        => open
        );
end Behavioral;
