
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_dual_counter is
end tb_dual_counter;

architecture Behavioral of tb_dual_counter is

    --------------------------------------------------
    -- Input Signals
    --------------------------------------------------

    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '1';
    signal speed_sel : STD_LOGIC := '0';

    --------------------------------------------------
    -- Output Signals
    --------------------------------------------------

    signal cnt1_o    : STD_LOGIC_VECTOR(3 downto 0);
    signal cnt2_o    : STD_LOGIC_VECTOR(3 downto 0);
    signal state     : STD_LOGIC;

begin

    --------------------------------------------------
    -- Device Under Test (DUT)
    --------------------------------------------------

    DUT: entity work.dual_counter
        generic map (
            DIV_SLOW => 8,
            DIV_FAST => 2
        )
        port map (
            clk       => clk,
            rst       => rst,
            speed_sel => speed_sel,
            cnt1_o    => cnt1_o,
            cnt2_o    => cnt2_o,
            state     => state
        );

    --------------------------------------------------
    -- Clock Generation
    -- Clock Period = 10 ns (100 MHz)
    --------------------------------------------------

    clock_process: process
    begin
        while true loop
            clk <= '0';
            wait for 5 ns;

            clk <= '1';
            wait for 5 ns;
        end loop;
    end process;

    --------------------------------------------------
    -- Reset Process
    -- Active-High Reset
    --------------------------------------------------

    reset_process: process
    begin
        rst <= '1';
        wait for 20 ns;

        rst <= '0';

        wait;
    end process;

    --------------------------------------------------
    -- Simulation Process
    -- Slow Speed: 0 (1 Hz)
    -- Fast Speed: 1 (4 Hz)
    --------------------------------------------------

    simulation_process: process
    begin

        -- Test 1: Slow Speed
        speed_sel <= '0';
        wait for 5 us;

        -- Test 2: Fast Speed
        speed_sel <= '1';
        wait for 5 us;

        -- Test 3: Switch back to Slow Speed
        speed_sel <= '0';
        wait for 5 us;

        -- End Simulation
        wait;

    end process;

end Behavioral;
