
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_switch4_common is
end tb_switch4_common;

architecture Behavioral of tb_switch4_common is

    signal clk        : STD_LOGIC := '0';
    signal clk_enable : STD_LOGIC := '1';
    signal rst        : STD_LOGIC := '1';
    signal scl, sda   : STD_LOGIC;
    signal sw_a       : STD_LOGIC_VECTOR(3 downto 0) := "1010";
    signal sw_b       : STD_LOGIC_VECTOR(3 downto 0) := "0101";
    signal role_a     : STD_LOGIC := '1';
    signal role_b     : STD_LOGIC := '0';
    signal led_a      : STD_LOGIC_VECTOR(7 downto 0);
    signal led_b      : STD_LOGIC_VECTOR(7 downto 0);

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

    U_Board_A : entity work.top_switch4_common
        generic map (
            HALF_DIV => 5, EXCHANGE_TICKS => 2000, BLINK_TICKS => 1000
        )
        port map (
            clk => clk, rst => rst, sw => sw_a, role_sw => role_a,
            led => led_a, scl => scl, sda => sda
        );

    U_Board_B : entity work.top_switch4_common
        generic map (
            HALF_DIV => 5, EXCHANGE_TICKS => 2000, BLINK_TICKS => 1000
        )
        port map (
            clk => clk, rst => rst, sw => sw_b, role_sw => role_b,
            led => led_b, scl => scl, sda => sda
        );

    Stimulus_Process : process
    begin
        -- Phase 1: A Master, B Slave.
        rst <= '1';
        wait for 200 ns;
        rst <= '0';
        wait for 150 us;
        assert led_a = "10100101" and led_b = "01011010"
            report "FAIL: phase 1 exchange" severity error;

        -- Flipping role switches while running must do nothing.
        role_a <= '0';
        role_b <= '1';
        wait for 60 us;
        assert led_a = "10100101" and led_b = "01011010"
            report "FAIL: role must stay latched while running"
            severity error;

        -- Phase 2: reset with swapped roles, B is now Master.
        sw_a <= "0011";
        sw_b <= "1100";
        rst <= '1';
        wait for 200 ns;
        rst <= '0';
        wait for 150 us;
        assert led_a = "00111100" and led_b = "11000011"
            report "FAIL: phase 2 swapped-role exchange"
            severity error;

        report "ALL TESTS PASSED" severity note;
        clk_enable <= '0';
        wait;
    end process;

end Behavioral;
