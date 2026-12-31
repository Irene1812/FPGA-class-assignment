library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_switch4_master is
    generic (
        HALF_DIV       : integer := 500;
        EXCHANGE_TICKS : integer := 1000000;  -- 10 ms at 100 MHz
        BLINK_TICKS    : integer := 25000000  -- 0.25 s at 100 MHz
    );
    port (
        clk : in    STD_LOGIC;
        rst : in    STD_LOGIC;
        sw  : in    STD_LOGIC_VECTOR(3 downto 0);
        led : out   STD_LOGIC_VECTOR(7 downto 0);
        scl : inout STD_LOGIC;
        sda : inout STD_LOGIC
    );
end top_switch4_master;

architecture Behavioral of top_switch4_master is

    type ctrl_type is (WAIT_TICK, START_WRITE, WAIT_WRITE,
                       START_READ, WAIT_READ);
    signal ctrl : ctrl_type := WAIT_TICK;

    signal sw_meta, sw_sync : STD_LOGIC_VECTOR(3 downto 0)
                              := (others => '0');
    signal own_status   : STD_LOGIC_VECTOR(7 downto 0);
    signal seq_reg      : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal tx_frame     : STD_LOGIC_VECTOR(31 downto 0);
    signal rx_frame     : STD_LOGIC_VECTOR(31 downto 0);
    signal other_status : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal error_reg    : STD_LOGIC := '0';

    signal start_i      : STD_LOGIC := '0';
    signal rw_i         : STD_LOGIC := '0';
    signal busy_i       : STD_LOGIC;
    signal done_i       : STD_LOGIC;
    signal ack_error_i  : STD_LOGIC;
    signal bytes_done_i : STD_LOGIC_VECTOR(4 downto 0);

    signal tick_cnt  : integer range 0 to EXCHANGE_TICKS-1 := 0;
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

    U_Master : entity work.i2c_master_nbyte
        generic map (HALF_DIV => HALF_DIV, N_BYTES => 4)
        port map (
            clk => clk, rst => rst, start => start_i,
            rw => rw_i, addr => "1010000",
            tx_bytes => tx_frame, rx_bytes => rx_frame,
            busy => busy_i, done => done_i,
            ack_error => ack_error_i, bytes_done => bytes_done_i,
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

    Control_Process : process(clk, rst)
    begin
        if rst = '1' then
            ctrl         <= WAIT_TICK;
            tick_cnt     <= 0;
            start_i      <= '0';
            rw_i         <= '0';
            seq_reg      <= (others => '0');
            other_status <= (others => '0');
            error_reg    <= '0';
        elsif rising_edge(clk) then
            start_i <= '0';
            case ctrl is

                when WAIT_TICK =>
                    if tick_cnt = EXCHANGE_TICKS-1 then
                        tick_cnt <= 0;
                        ctrl     <= START_WRITE;
                    else
                        tick_cnt <= tick_cnt + 1;
                    end if;

                when START_WRITE =>
                    rw_i    <= '0';
                    start_i <= '1';
                    ctrl    <= WAIT_WRITE;

                when WAIT_WRITE =>
                    if done_i = '1' then
                        if ack_error_i = '1' then
                            error_reg <= '1';
                            ctrl      <= WAIT_TICK;
                        else
                            ctrl <= START_READ;
                        end if;
                    end if;

                when START_READ =>
                    rw_i    <= '1';
                    start_i <= '1';
                    ctrl    <= WAIT_READ;

                when WAIT_READ =>
                    if done_i = '1' then
                        seq_reg <= STD_LOGIC_VECTOR(
                                       UNSIGNED(seq_reg) + 1);
                        if ack_error_i = '1' then
                            error_reg <= '1';
                        elsif frame_ok(rx_frame) then
                            other_status <= rx_frame(27 downto 24);
                            error_reg    <= '0';
                        else
                            error_reg <= '1';  -- keep old status
                        end if;
                        ctrl <= WAIT_TICK;
                    end if;

            end case;
        end if;
    end process;

end Behavioral;
