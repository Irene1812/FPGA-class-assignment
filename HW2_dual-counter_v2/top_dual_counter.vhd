
------------------------------------------------------------
-- Top Dual Counter
-- Board       : EGO-XZ7
-- Reset       : SW7
-- Speed Select: SW6
--              '0' = Slow (1 Hz)
--              '1' = Fast (4 Hz)
------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_dual_counter is
    Generic (
        DIV_SLOW : natural := 99_999_999;
        DIV_FAST : natural := 24_999_999
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        speed_sel : in STD_LOGIC;

        led : out STD_LOGIC_VECTOR(7 downto 0)
    );
end top_dual_counter;

architecture Behavioral of top_dual_counter is

    --------------------------------------------------
    -- Internal Signals
    --------------------------------------------------

    signal cnt1_t : STD_LOGIC_VECTOR(3 downto 0);
    signal cnt2_t : STD_LOGIC_VECTOR(3 downto 0);
    signal state_t : STD_LOGIC;

begin

    --------------------------------------------------
    -- Dual Counter Module
    --------------------------------------------------

    U1 : entity work.dual_counter
        generic map (
            DIV_SLOW => DIV_SLOW,
            DIV_FAST => DIV_FAST
        )
        port map (
            clk       => clk,
            rst       => rst,
            speed_sel => speed_sel,

            cnt1_o    => cnt1_t,
            cnt2_o    => cnt2_t,
            state     => state_t
        );

    --------------------------------------------------
    -- LED Display
    -- LED[7:4] : Counter 1
    -- LED[3:0] : Counter 2
    --------------------------------------------------

    led <= cnt1_t & cnt2_t;

end Behavioral;
