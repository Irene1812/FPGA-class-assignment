library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity pingpong_left_top is
    Port (
        clk       : in    STD_LOGIC;
        rst       : in    STD_LOGIC;
        start_btn : in    STD_LOGIC;
        hit_btn   : in    STD_LOGIC;
        led       : out   STD_LOGIC_VECTOR(7 downto 0);
        DATA      : inout STD_LOGIC
    );
end pingpong_left_top;

architecture Behavioral of pingpong_left_top is
begin
    Top : entity work.pingpong_top
        generic map (PLAYER_SIDE => '0')
        port map (
            clk => clk, rst => rst, start_btn => start_btn,
            hit_btn => hit_btn, led => led, DATA => DATA
        );
end Behavioral;
