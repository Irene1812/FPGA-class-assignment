library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity i2c_master_nbyte is
    generic (
        -- Clock cycles per half bit. 100 MHz / (2 * 500) = 100 kHz.
        HALF_DIV : integer := 500;
        N_BYTES  : integer := 4
    );
    port (
        clk       : in    STD_LOGIC;
        rst       : in    STD_LOGIC;  -- active high
        start     : in    STD_LOGIC;  -- one-cycle pulse, ignored while busy
        rw        : in    STD_LOGIC;  -- '0' = write, '1' = read
        addr      : in    STD_LOGIC_VECTOR(6 downto 0);
        tx_bytes  : in    STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        rx_bytes  : out   STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        busy      : out   STD_LOGIC;
        done      : out   STD_LOGIC;  -- one-cycle pulse at the end
        ack_error : out   STD_LOGIC;  -- '1' if the slave did not ACK
        bytes_done : out  STD_LOGIC_VECTOR(4 downto 0);
        scl       : inout STD_LOGIC;
        sda       : inout STD_LOGIC
    );
end i2c_master_nbyte;

architecture Behavioral of i2c_master_nbyte is

    type state_type is (
        IDLE, START_HOLD,
        BIT_LOW, BIT_HIGH, ACK_LOW, ACK_HIGH,
        RX_LOW, RX_HIGH, ACK_NACK_LOW, ACK_NACK_HIGH,
        STOP_LOW, STOP_HIGH, STOP_RELEASE, FINISH
    );
    signal state : state_type := IDLE;

    -- phase 0 = address byte, 1 = data byte (write only)
    signal phase        : integer range 0 to 1 := 0;
    signal rw_latched   : STD_LOGIC := '0';
    signal addr_latched : STD_LOGIC_VECTOR(6 downto 0) := (others => '0');
    signal timer        : integer range 0 to HALF_DIV - 1 := 0;
    signal shift_reg    : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal bit_cnt      : integer range 0 to 7 := 0;
    signal tx_wide      : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                          := (others => '0');
    signal rx_wide      : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                          := (others => '0');
    signal rx_shift     : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal byte_cnt     : integer range 0 to N_BYTES-1 := 0;
    signal done_cnt     : integer range 0 to 31 := 0;
    signal scl_low      : STD_LOGIC := '0';
    signal sda_low      : STD_LOGIC := '0';
    signal busy_reg     : STD_LOGIC := '0';
    signal ack_err_reg  : STD_LOGIC := '0';

    -- 'H' is the weak high used by the testbench pull-up model.
    function is_high(s : STD_LOGIC) return boolean is
    begin
        return (s = '1') or (s = 'H');
    end function;

begin

    -- Open-drain drivers: pull low or release, never drive high.
    scl <= '0' when scl_low = '1' else 'Z';
    sda <= '0' when sda_low = '1' else 'Z';

    rx_bytes  <= rx_wide;
    bytes_done <= STD_LOGIC_VECTOR(TO_UNSIGNED(done_cnt, 5));
    busy      <= busy_reg;
    ack_error <= ack_err_reg;

    FSM_Process : process(clk, rst)
    begin
        if rst = '1' then
            state       <= IDLE;
            phase       <= 0;
            timer       <= 0;
            bit_cnt     <= 0;
            scl_low     <= '0';
            sda_low     <= '0';
            busy_reg    <= '0';
            ack_err_reg <= '0';
            rx_wide     <= (others => '0');
            byte_cnt    <= 0;
            done_cnt    <= 0;
            done        <= '0';
        elsif rising_edge(clk) then
            done <= '0';  -- default, FINISH pulses it for one cycle

            case state is

                when IDLE =>
                    scl_low  <= '0';
                    sda_low  <= '0';
                    busy_reg <= '0';
                    timer    <= 0;
                    if start = '1' then
                        tx_wide     <= tx_bytes;
                        byte_cnt    <= 0;
                        done_cnt    <= 0;
                        rx_wide     <= (others => '0');
                        rw_latched  <= rw;
                        addr_latched <= addr;
                        ack_err_reg <= '0';
                        busy_reg    <= '1';
                        phase       <= 0;
                        sda_low     <= '1';  -- START: SDA falls, SCL high
                        state       <= START_HOLD;
                    end if;

                when START_HOLD =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '1';
                        bit_cnt <= 0;
                        shift_reg <= addr_latched & rw_latched;
                        state <= BIT_LOW;
                    else
                        timer <= timer + 1;
                    end if;

                when BIT_LOW =>
                    sda_low <= not shift_reg(7);  -- set data while SCL low
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '0';           -- SCL rises, data valid
                        state   <= BIT_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when BIT_HIGH =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '1';
                        if bit_cnt = 7 then
                            state <= ACK_LOW;
                        else
                            shift_reg <= shift_reg(6 downto 0) & '0';
                            bit_cnt   <= bit_cnt + 1;
                            state     <= BIT_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_LOW =>
                    sda_low <= '0';  -- release SDA for the slave ACK
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= ACK_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_HIGH =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '1';
                        if is_high(sda) then
                            -- NACK: slave missing or wrong address, abort.
                            ack_err_reg <= '1';
                            state       <= STOP_LOW;
                        elsif phase = 0 and rw_latched = '0' then
                            -- Load byte0, shift the wide register left.
                            shift_reg <= tx_wide(N_BYTES*8-1
                                                 downto N_BYTES*8-8);
                            for i in N_BYTES*8-1 downto 8 loop
                                tx_wide(i) <= tx_wide(i-8);
                            end loop;
                            tx_wide(7 downto 0) <= (others => '0');
                            bit_cnt <= 0;
                            phase   <= 1;
                            state   <= BIT_LOW;
                        elsif phase = 0 then
                            bit_cnt  <= 0;
                            byte_cnt <= 0;
                            state    <= RX_LOW;
                        else
                            -- One data byte ACKed.
                            done_cnt <= done_cnt + 1;
                            if byte_cnt = N_BYTES-1 then
                                state <= STOP_LOW;
                            else
                                byte_cnt  <= byte_cnt + 1;
                                shift_reg <= tx_wide(N_BYTES*8-1
                                                     downto N_BYTES*8-8);
                                for i in N_BYTES*8-1 downto 8 loop
                                    tx_wide(i) <= tx_wide(i-8);
                                end loop;
                                tx_wide(7 downto 0) <= (others => '0');
                                bit_cnt <= 0;
                                state   <= BIT_LOW;
                            end if;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when RX_LOW =>
                    sda_low <= '0';  -- slave drives the data bit
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= RX_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when RX_HIGH =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '1';
                        if is_high(sda) then
                            rx_shift <= rx_shift(6 downto 0) & '1';
                        else
                            rx_shift <= rx_shift(6 downto 0) & '0';
                        end if;
                        if bit_cnt = 7 then
                            -- Append the finished byte to rx_wide.
                            for i in N_BYTES*8-1 downto 8 loop
                                rx_wide(i) <= rx_wide(i-8);
                            end loop;
                            if is_high(sda) then
                                rx_wide(7 downto 0)
                                    <= rx_shift(6 downto 0) & '1';
                            else
                                rx_wide(7 downto 0)
                                    <= rx_shift(6 downto 0) & '0';
                            end if;
                            done_cnt <= done_cnt + 1;
                            state <= ACK_NACK_LOW;
                        else
                            bit_cnt <= bit_cnt + 1;
                            state   <= RX_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_NACK_LOW =>
                    -- ACK while more bytes are wanted, NACK on the last.
                    if byte_cnt = N_BYTES-1 then
                        sda_low <= '0';
                    else
                        sda_low <= '1';
                    end if;
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= ACK_NACK_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_NACK_HIGH =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '1';
                        if byte_cnt = N_BYTES-1 then
                            state <= STOP_LOW;
                        else
                            byte_cnt <= byte_cnt + 1;
                            bit_cnt  <= 0;
                            state    <= RX_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when STOP_LOW =>
                    sda_low <= '1';
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        scl_low <= '0';  -- SCL rises first
                        state   <= STOP_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when STOP_HIGH =>
                    if timer = HALF_DIV - 1 then
                        timer   <= 0;
                        sda_low <= '0';  -- STOP: SDA rises, SCL high
                        state   <= STOP_RELEASE;
                    else
                        timer <= timer + 1;
                    end if;

                when STOP_RELEASE =>
                    if timer = HALF_DIV - 1 then
                        timer <= 0;
                        state <= FINISH;
                    else
                        timer <= timer + 1;
                    end if;

                when FINISH =>
                    busy_reg <= '0';
                    done     <= '1';
                    state    <= IDLE;

            end case;
        end if;
    end process;

end Behavioral;