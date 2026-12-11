library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_breathing_light is
end tb_breathing_light;

architecture behavior of tb_breathing_light is

    component breathing_light
        Generic (
            STEP_DIVIDER : positive := 1000000
			-- 1000000 for FPGA
			-- 1000 for simulation
        );
        Port (
            clk : in  STD_LOGIC;
            rst : in  STD_LOGIC;
            pwm : out STD_LOGIC
        );
    end component;

    -- Inputs
    signal clock : STD_LOGIC := '0';
    signal reset : STD_LOGIC := '0';

    -- Output
    signal pwm : STD_LOGIC;

    -- Clock period = 10 ns (100 MHz)
    constant clock_period : time := 10 ns;

begin

    -- Instantiate UUT
    uut: breathing_light
        generic map (
            STEP_DIVIDER => 1000
        )
        port map (
            clk => clock,
            rst => reset,
            pwm => pwm
        );

    -- Clock process
    clock_process : process
    begin
        clock <= '0';
        wait for clock_period / 2;

        clock <= '1';
        wait for clock_period / 2;
    end process;

    -- Reset and simulation process
    stim_proc : process
    begin

        -- Reset (active low)
        reset <= '1';
        wait for 100 ns;

        -- Start breathing light
        reset <= '0';

        -- Keep simulation running
        wait;

    end process;

end behavior;