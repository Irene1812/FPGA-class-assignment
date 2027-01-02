
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity i2c_master_nbyte is
    generic (
        HALF_DIV : integer := 500;  -- 100 MHz / (2*500) = 100 kHz
        N_BYTES  : integer := 4
    );
    port (
        clk        : in    STD_LOGIC;
        rst        : in    STD_LOGIC;
        start      : in    STD_LOGIC;
        rw         : in    STD_LOGIC;
        addr       : in    STD_LOGIC_VECTOR(6 downto 0);
        tx_bytes   : in    STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        rx_bytes   : out   STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        busy       : out   STD_LOGIC;
        done       : out   STD_LOGIC;
        ack_error  : out   STD_LOGIC;
        bytes_done : out   STD_LOGIC_VECTOR(4 downto 0);
        scl        : inout STD_LOGIC;
        sda        : inout STD_LOGIC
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

    -- Communication_FSM registers
    signal timer    : integer range 0 to HALF_DIV-1 := 0;
    signal bit_cnt  : integer range 0 to 7 := 0;
    signal byte_cnt : integer range 0 to N_BYTES-1 := 0;
    signal phase    : integer range 0 to 1 := 0;  -- 0 addr, 1 data
    signal scl_low  : STD_LOGIC := '0';
    signal busy_reg : STD_LOGIC := '0';
    signal sda_fsm  : STD_LOGIC := '0';  -- START / STOP drive

    -- TX_Control registers
    signal rw_latched   : STD_LOGIC := '0';
    signal addr_latched : STD_LOGIC_VECTOR(6 downto 0) := (others => '0');
    signal tx_wide      : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                          := (others => '0');
    signal shift_reg    : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal sda_tx       : STD_LOGIC := '0';

    -- RX_Control registers
    signal rx_wide     : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                         := (others => '0');
    signal rx_shift    : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal done_cnt    : integer range 0 to 31 := 0;
    signal ack_err_reg : STD_LOGIC := '0';
    signal sda_rx      : STD_LOGIC := '0';

    -- Event decode (combinational, not a process)
    signal tick     : STD_LOGIC;
    signal sda_high : STD_LOGIC;

begin

    tick     <= '1' when timer = HALF_DIV-1 else '0';
    sda_high <= '1' when (sda = '1' or sda = 'H') else '0';

    scl <= '0' when scl_low = '1' else 'Z';
    sda <= '0' when (sda_fsm = '1' or sda_tx = '1' or sda_rx = '1')
           else 'Z';

    rx_bytes   <= rx_wide;
    bytes_done <= STD_LOGIC_VECTOR(TO_UNSIGNED(done_cnt, 5));
    busy       <= busy_reg;
    ack_error  <= ack_err_reg;

    ------------------------------------------------------------------
    -- Communication_FSM: sequence and timing only.
    ------------------------------------------------------------------
    Communication_FSM : process(clk, rst)
    begin
        if rst = '1' then
            state    <= IDLE;
            timer    <= 0;
            bit_cnt  <= 0;
            byte_cnt <= 0;
            phase    <= 0;
            scl_low  <= '0';
            busy_reg <= '0';
            sda_fsm  <= '0';
            done     <= '0';
        elsif rising_edge(clk) then
            done <= '0';
            case state is

                when IDLE =>
                    scl_low  <= '0';
                    sda_fsm  <= '0';
                    busy_reg <= '0';
                    timer    <= 0;
                    if start = '1' then
                        byte_cnt <= 0;
                        phase    <= 0;
                        busy_reg <= '1';
                        sda_fsm  <= '1';  -- START
                        state    <= START_HOLD;
                    end if;

                when START_HOLD =>
                    if tick = '1' then
                        timer   <= 0;
                        sda_fsm <= '0';  -- TX_Control drives SDA now
                        scl_low <= '1';
                        bit_cnt <= 0;
                        state   <= BIT_LOW;
                    else
                        timer <= timer + 1;
                    end if;

                when BIT_LOW =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= BIT_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when BIT_HIGH =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '1';
                        if bit_cnt = 7 then
                            state <= ACK_LOW;
                        else
                            bit_cnt <= bit_cnt + 1;
                            state   <= BIT_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_LOW =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= ACK_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_HIGH =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '1';
                        if sda_high = '1' then
                            state <= STOP_LOW;  -- NACK, abort
                        elsif phase = 0 and rw_latched = '0' then
                            bit_cnt <= 0;
                            phase   <= 1;
                            state   <= BIT_LOW;
                        elsif phase = 0 then
                            bit_cnt  <= 0;
                            byte_cnt <= 0;
                            state    <= RX_LOW;
                        elsif byte_cnt = N_BYTES-1 then
                            state <= STOP_LOW;
                        else
                            byte_cnt <= byte_cnt + 1;
                            bit_cnt  <= 0;
                            state    <= BIT_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when RX_LOW =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= RX_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when RX_HIGH =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '1';
                        if bit_cnt = 7 then
                            state <= ACK_NACK_LOW;
                        else
                            bit_cnt <= bit_cnt + 1;
                            state   <= RX_LOW;
                        end if;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_NACK_LOW =>
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= ACK_NACK_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when ACK_NACK_HIGH =>
                    if tick = '1' then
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
                    sda_fsm <= '1';
                    if tick = '1' then
                        timer   <= 0;
                        scl_low <= '0';
                        state   <= STOP_HIGH;
                    else
                        timer <= timer + 1;
                    end if;

                when STOP_HIGH =>
                    if tick = '1' then
                        timer   <= 0;
                        sda_fsm <= '0';  -- STOP
                        state   <= STOP_RELEASE;
                    else
                        timer <= timer + 1;
                    end if;

                when STOP_RELEASE =>
                    if tick = '1' then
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

    ------------------------------------------------------------------
    -- TX_Control: latch inputs, load/shift bytes, drive SDA in TX.
    ------------------------------------------------------------------
    TX_Control : process(clk, rst)
    begin
        if rst = '1' then
            rw_latched   <= '0';
            addr_latched <= (others => '0');
            tx_wide      <= (others => '0');
            shift_reg    <= (others => '0');
            sda_tx       <= '0';
        elsif rising_edge(clk) then
            case state is

                when IDLE =>
                    sda_tx <= '0';
                    if start = '1' then
                        tx_wide      <= tx_bytes;
                        rw_latched   <= rw;
                        addr_latched <= addr;
                    end if;

                when START_HOLD =>
                    if tick = '1' then
                        shift_reg <= addr_latched & rw_latched;
                        -- Take over SDA from sda_fsm without a gap:
                        -- releasing it while SCL is high would be STOP.
                        sda_tx <= not addr_latched(6);
                    end if;

                when BIT_LOW =>
                    sda_tx <= not shift_reg(7);

                when BIT_HIGH =>
                    if tick = '1' and bit_cnt /= 7 then
                        shift_reg <= shift_reg(6 downto 0) & '0';
                    end if;

                when ACK_LOW =>
                    sda_tx <= '0';  -- release for slave ACK

                when ACK_HIGH =>
                    if tick = '1' and sda_high = '0'
                       and rw_latched = '0'
                       and (phase = 0 or byte_cnt /= N_BYTES-1) then
                        -- Load next data byte, shift wide register.
                        shift_reg <= tx_wide(N_BYTES*8-1
                                             downto N_BYTES*8-8);
                        for i in N_BYTES*8-1 downto 8 loop
                            tx_wide(i) <= tx_wide(i-8);
                        end loop;
                        tx_wide(7 downto 0) <= (others => '0');
                    end if;

                when others =>
                    sda_tx <= '0';

            end case;
        end if;
    end process;

    ------------------------------------------------------------------
    -- RX_Control: sample ACK, collect read bytes, drive ACK/NACK.
    ------------------------------------------------------------------
    RX_Control : process(clk, rst)
    begin
        if rst = '1' then
            rx_wide     <= (others => '0');
            rx_shift    <= (others => '0');
            done_cnt    <= 0;
            ack_err_reg <= '0';
            sda_rx      <= '0';
        elsif rising_edge(clk) then
            case state is

                when IDLE =>
                    sda_rx <= '0';
                    if start = '1' then
                        rx_wide     <= (others => '0');
                        done_cnt    <= 0;
                        ack_err_reg <= '0';
                    end if;

                when ACK_HIGH =>
                    if tick = '1' then
                        if sda_high = '1' then
                            ack_err_reg <= '1';
                        elsif phase = 1 then
                            done_cnt <= done_cnt + 1;
                        end if;
                    end if;

                when RX_HIGH =>
                    if tick = '1' then
                        rx_shift <= rx_shift(6 downto 0) & sda_high;
                        if bit_cnt = 7 then
                            for i in N_BYTES*8-1 downto 8 loop
                                rx_wide(i) <= rx_wide(i-8);
                            end loop;
                            rx_wide(7 downto 0)
                                <= rx_shift(6 downto 0) & sda_high;
                            done_cnt <= done_cnt + 1;
                        end if;
                    end if;

                when ACK_NACK_LOW =>
                    -- ACK while more bytes wanted, NACK on last.
                    if byte_cnt = N_BYTES-1 then
                        sda_rx <= '0';
                    else
                        sda_rx <= '1';
                    end if;

                when RX_LOW | STOP_LOW =>
                    sda_rx <= '0';  -- release only while SCL low

                when others =>
                    null;  -- hold ACK through ACK_NACK_HIGH

            end case;
        end if;
    end process;

end Behavioral;
