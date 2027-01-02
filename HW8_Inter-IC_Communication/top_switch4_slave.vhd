library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_switch4_slave is
    generic (
        BLINK_TICKS : integer := 25000000  -- 0.25 s at 100 MHz
    );
    port (
        clk : in    STD_LOGIC;
        rst : in    STD_LOGIC;
        sw  : in    STD_LOGIC_VECTOR(3 downto 0);
        led : out   STD_LOGIC_VECTOR(7 downto 0);
        scl : inout STD_LOGIC;
        sda : inout STD_LOGIC
    );
end top_switch4_slave;

architecture Behavioral of top_switch4_slave is

    signal sw_meta, sw_sync : STD_LOGIC_VECTOR(3 downto 0)
                              := (others => '0');
    signal own_status   : STD_LOGIC_VECTOR(7 downto 0);
    signal seq_reg      : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal tx_frame     : STD_LOGIC_VECTOR(31 downto 0);
    signal rx_frame     : STD_LOGIC_VECTOR(31 downto 0);
    signal rx_index_i   : STD_LOGIC_VECTOR(4 downto 0);
    signal rx_valid_i   : STD_LOGIC;
    signal rx_complete_i : STD_LOGIC;
    signal other_status : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal error_reg    : STD_LOGIC := '0';

    signal blink_cnt : integer range 0 to BLINK_TICKS-1 := 0;
    signal blink_on  : STD_LOGIC := '1';

    function frame_ok(f : STD_LOGIC_VECTOR(31 downto 0))
        return boolean is
    begin
        return (f(15 downto 8) = not f(31 downto 24))
           and (f(7 downto 0) = (f(31 downto 24) xor f(23 downto 16)
                                 xor f(15 downto 8)));
    end function;

begin

    own_status <= "0000" & sw_sync;
    tx_frame <= own_status & seq_reg & (not own_status)
                & (own_status xor seq_reg xor (not own_status));

    led(7 downto 4) <= sw_sync;
    led(3 downto 0) <= other_status
                       when (error_reg = '0' or blink_on = '1')
                       else "0000";

    U_Slave : entity work.i2c_slave_nbyte
        generic map (N_BYTES => 4)
        port map (
            clk => clk, rst => rst,
            tx_bytes => tx_frame, rx_bytes => rx_frame,
            rx_index => rx_index_i, rx_valid => rx_valid_i,
            rx_complete => rx_complete_i,
            scl => scl, sda => sda
        );

    Sync_Process : process(clk, rst)
    begin
        if rst = '1' then
            sw_meta <= (others => '0');
            sw_sync <= (others => '0');
        elsif rising_edge(clk) then
            sw_meta <= sw;
            sw_sync <= sw_meta;
        end if;
    end process;

    Blink_Process : process(clk, rst)
    begin
        if rst = '1' then
            blink_cnt <= 0;
            blink_on  <= '1';
        elsif rising_edge(clk) then
            if blink_cnt = BLINK_TICKS-1 then
                blink_cnt <= 0;
                blink_on  <= not blink_on;
            else
                blink_cnt <= blink_cnt + 1;
            end if;
        end if;
    end process;

    Receive_Process : process(clk, rst)
    begin
        if rst = '1' then
            seq_reg      <= (others => '0');
            other_status <= (others => '0');
            error_reg    <= '0';
        elsif rising_edge(clk) then
            if rx_complete_i = '1' then
                seq_reg <= STD_LOGIC_VECTOR(UNSIGNED(seq_reg) + 1);
                if frame_ok(rx_frame) then
                    other_status <= rx_frame(27 downto 24);
                    error_reg    <= '0';
                else
                    error_reg <= '1';  -- keep old status
                end if;
            end if;
        end if;
    end process;

end Behavioral;