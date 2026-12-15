
------------------------------------------------------------
-- Top Single Counter
-- Board : EGO-XZ7
-- Reset : SW7
-- Pause : SW6
-- Output: LED[7:0]
------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_single_counter is
    Generic (
        DIV_MAX : integer := 24_999_999
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        pause : in STD_LOGIC;

        led : out STD_LOGIC_VECTOR(7 downto 0)
    );
end top_single_counter;

architecture Behavioral of top_single_counter is

    --------------------------------------------------
    -- Internal Signals
    --------------------------------------------------

    signal count1_t : STD_LOGIC_VECTOR(3 downto 0);
    signal count2_t : STD_LOGIC_VECTOR(7 downto 0);
    signal state_t  : STD_LOGIC;

begin

    --------------------------------------------------
    -- Single Counter Module
    --------------------------------------------------

    U1 : entity work.single_counter
        generic map (
            DIV_MAX => DIV_MAX
        )
        port map (
            clk    => clk,
            rst    => rst,
            pause  => pause,

            count1 => count1_t,
            count2 => count2_t,
            state  => state_t,

            led    => led
        );

end Behavioral;
