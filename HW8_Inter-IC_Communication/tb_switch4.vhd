
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_switch4 is
end tb_switch4;

architecture Behavioral of tb_switch4 is

    signal clk        : STD_LOGIC := '0';
    signal clk_enable : STD_LOGIC := '1';
    signal rst        : STD_LOGIC := '1';
    signal scl, sda   : STD_LOGIC;
    signal sw_master  : STD_LOGIC_VECTOR(3 downto 0) := "1010";
    signal sw_slave   : STD_LOGIC_VECTOR(3 downto 0) := "0101";
    signal led_master : STD_LOGIC_VECTOR(7 downto 0);
    signal led_slave  : STD_LOGIC_VECTOR(7 downto 0);

begin

    scl <= 'H';
    sda <= 'H';

    Clock_Process : process
    begin
        while clk_enable = '1' loop
            clk <= '0';
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
        end loop;
        wait;
    end process;

    U_Master : entity work.top_switch4_master
        generic map (
            HALF_DIV => 5, EXCHANGE_TICKS => 2000, BLINK_TICKS => 1000
        )
        port map (
            clk => clk, rst => rst, sw => sw_master,
            led => led_master, scl => scl, sda => sda
        );

    U_Slave : entity work.top_switch4_slave
        generic map (BLINK_TICKS => 1000)
        port map (
            clk => clk, rst => rst, sw => sw_slave,
            led => led_slave, scl => scl, sda => sda
        );

    Stimulus_Process : process
    begin
        rst <= '1';
        wait for 100 ns;
        rst <= '0';

        -- Several exchange rounds (each round is about 29 us here).
        wait for 150 us;
        assert led_master = "10100101"
            report "FAIL: master LED should be 1010 0101" severity error;
        assert led_slave = "01011010"
            report "FAIL: slave LED should be 0101 1010" severity error;

        sw_master <= "0011";
        sw_slave  <= "1100";
        wait for 150 us;
        assert led_master = "00111100"
            report "FAIL: master LED should be 0011 1100" severity error;
        assert led_slave = "11000011"
            report "FAIL: slave LED should be 1100 0011" severity error;

        report "ALL TESTS PASSED" severity note;
        clk_enable <= '0';
        wait;
    end process;

end Behavioral;
