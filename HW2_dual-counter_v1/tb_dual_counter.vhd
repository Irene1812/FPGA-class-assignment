library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_dual_counter is
end tb_dual_counter;

architecture Behavioral of tb_dual_counter is

    signal clk    : STD_LOGIC := '0';
    signal rst    : STD_LOGIC := '0';
    signal cnt1_o : STD_LOGIC_VECTOR(3 downto 0);
    signal cnt2_o : STD_LOGIC_VECTOR(7 downto 0);
	signal state  : STD_LOGIC;

begin

    DUT: entity work.dual_counter
        port map (
            clk    => clk,
            rst    => rst,
            cnt1_o => cnt1_o,
            cnt2_o => cnt2_o,
			state  => state
        );

    clock_process: process
    begin

        while true loop

            clk <= '0';
            wait for 5 ns;

            clk <= '1';
            wait for 5 ns;

        end loop;

    end process;

    reset_process: process
    begin

        rst <= '0';

        wait for 20 ns;

        rst <= '1';

        wait;

    end process;

    simulation_process: process
    begin

        wait for 3 us;

        wait;

    end process;

end Behavioral;