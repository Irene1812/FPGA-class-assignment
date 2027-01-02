library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_switch4_common is
    generic (
        HALF_DIV       : integer := 500;
        EXCHANGE_TICKS : integer := 1000000;
        BLINK_TICKS    : integer := 25000000
    );
    port (
        clk     : in    STD_LOGIC;
        rst     : in    STD_LOGIC;
        sw      : in    STD_LOGIC_VECTOR(3 downto 0);
        role_sw : in    STD_LOGIC;  -- SW6: 1 = Master, 0 = Slave
        led     : out   STD_LOGIC_VECTOR(7 downto 0);
        scl     : inout STD_LOGIC;
        sda     : inout STD_LOGIC
    );
end top_switch4_common;

architecture Behavioral of top_switch4_common is

    signal role_meta   : STD_LOGIC := '0';
    signal role_sync   : STD_LOGIC := '0';
    signal role_reg    : STD_LOGIC := '0';  -- latched role
    signal rst_master  : STD_LOGIC;
    signal rst_slave   : STD_LOGIC;
    signal led_master  : STD_LOGIC_VECTOR(7 downto 0);
    signal led_slave   : STD_LOGIC_VECTOR(7 downto 0);

begin

    -- Inactive side held in reset: its SDA/SCL stay released.
    rst_master <= rst or (not role_reg);
    rst_slave  <= rst or role_reg;
    led <= led_master when role_reg = '1' else led_slave;

    U_Master_Top : entity work.top_switch4_master
        generic map (
            HALF_DIV => HALF_DIV,
            EXCHANGE_TICKS => EXCHANGE_TICKS,
            BLINK_TICKS => BLINK_TICKS
        )
        port map (
            clk => clk, rst => rst_master, sw => sw,
            led => led_master, scl => scl, sda => sda
        );

    U_Slave_Top : entity work.top_switch4_slave
        generic map (BLINK_TICKS => BLINK_TICKS)
        port map (
            clk => clk, rst => rst_slave, sw => sw,
            led => led_slave, scl => scl, sda => sda
        );

    -- Role is sampled only while reset is held.
    Role_Process : process(clk)
    begin
        if rising_edge(clk) then
            role_meta <= role_sw;
            role_sync <= role_meta;
            if rst = '1' then
                role_reg <= role_sync;
            end if;
        end if;
    end process;

end Behavioral;