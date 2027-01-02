
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity i2c_slave_nbyte is
    generic (
        N_BYTES : integer := 4
    );
    port (
        clk         : in    STD_LOGIC;
        rst         : in    STD_LOGIC;
        tx_bytes    : in    STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        rx_bytes    : out   STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0);
        rx_index    : out   STD_LOGIC_VECTOR(4 downto 0);
        rx_valid    : out   STD_LOGIC;
        rx_complete : out   STD_LOGIC;
        scl         : inout STD_LOGIC;
        sda         : inout STD_LOGIC
    );
end i2c_slave_nbyte;

architecture Behavioral of i2c_slave_nbyte is

    constant SLAVE_ADDR : STD_LOGIC_VECTOR(6 downto 0) := "1010000";

    type state_type is (
        IDLE, RX_ADDR, ACK_ADDR, RECEIVE_DATA, ACK_DATA,
        SEND_DATA, RX_ACK, WAIT_STOP
    );
    signal state : state_type := IDLE;

    -- Bus_Synchronizer registers
    signal scl_meta, scl_sync, scl_prev : STD_LOGIC := '1';
    signal sda_meta, sda_sync, sda_prev : STD_LOGIC := '1';

    -- Communication_FSM registers
    signal bit_cnt     : integer range 0 to 8 := 0;
    signal tx_bit_cnt  : integer range 0 to 8 := 0;
    signal rx_byte_cnt : integer range 0 to N_BYTES-1 := 0;
    signal tx_byte_cnt : integer range 0 to N_BYTES-1 := 0;
    signal rw_reg      : STD_LOGIC := '0';
    signal addr_match  : STD_LOGIC := '0';
    signal master_ack  : STD_LOGIC := '0';

    -- RX_Control registers
    signal shift_reg : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal rx_wide   : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                       := (others => '0');

    -- TX_Control registers
    signal tx_wide : STD_LOGIC_VECTOR(N_BYTES*8-1 downto 0)
                     := (others => '0');
    signal sda_low : STD_LOGIC := '0';

    -- Event decode (combinational, not a process)
    signal scl_rising  : STD_LOGIC;
    signal scl_falling : STD_LOGIC;
    signal start_cond  : STD_LOGIC;
    signal stop_cond   : STD_LOGIC;

    function to_level(s : STD_LOGIC) return STD_LOGIC is
    begin
        if (s = '1') or (s = 'H') then
            return '1';
        else
            return '0';
        end if;
    end function;

begin

    scl_rising  <= '1' when scl_prev = '0' and scl_sync = '1' else '0';
    scl_falling <= '1' when scl_prev = '1' and scl_sync = '0' else '0';
    start_cond  <= '1' when scl_sync = '1' and sda_prev = '1'
                            and sda_sync = '0' else '0';
    stop_cond   <= '1' when scl_sync = '1' and sda_prev = '0'
                            and sda_sync = '1' else '0';

    scl <= 'Z';
    sda <= '0' when sda_low = '1' else 'Z';
    rx_bytes <= rx_wide;
    rx_index <= STD_LOGIC_VECTOR(TO_UNSIGNED(rx_byte_cnt, 5));

    ------------------------------------------------------------------
    -- Bus_Synchronizer
    ------------------------------------------------------------------
    Bus_Sync : process(clk, rst)
    begin
        if rst = '1' then
            scl_meta <= '1'; scl_sync <= '1'; scl_prev <= '1';
            sda_meta <= '1'; sda_sync <= '1'; sda_prev <= '1';
        elsif rising_edge(clk) then
            scl_meta <= to_level(scl);
            scl_sync <= scl_meta;
            scl_prev <= scl_sync;
            sda_meta <= to_level(sda);
            sda_sync <= sda_meta;
            sda_prev <= sda_sync;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Communication_FSM: sequence, counters and flags only.
    ------------------------------------------------------------------
    Communication_FSM : process(clk, rst)
    begin
        if rst = '1' then
            state       <= IDLE;
            bit_cnt     <= 0;
            tx_bit_cnt  <= 0;
            rx_byte_cnt <= 0;
            tx_byte_cnt <= 0;
            rw_reg      <= '0';
            addr_match  <= '0';
            master_ack  <= '0';
        elsif rising_edge(clk) then
            if start_cond = '1' then
                state       <= RX_ADDR;
                bit_cnt     <= 0;
                addr_match  <= '0';
                rx_byte_cnt <= 0;
                tx_byte_cnt <= 0;
            elsif stop_cond = '1' then
                state <= IDLE;
            else
                case state is

                    when IDLE =>
                        null;

                    when RX_ADDR =>
                        if scl_rising = '1' and bit_cnt < 8 then
                            bit_cnt <= bit_cnt + 1;
                            if bit_cnt = 7 then
                                if shift_reg(6 downto 0)
                                   = SLAVE_ADDR then
                                    addr_match <= '1';
                                else
                                    addr_match <= '0';
                                end if;
                                rw_reg <= sda_sync;
                            end if;
                        end if;
                        if scl_falling = '1' and bit_cnt = 8 then
                            if addr_match = '1' then
                                state <= ACK_ADDR;
                            else
                                state <= IDLE;
                            end if;
                        end if;

                    when ACK_ADDR =>
                        if scl_falling = '1' then
                            if rw_reg = '0' then
                                bit_cnt <= 0;
                                state   <= RECEIVE_DATA;
                            else
                                tx_bit_cnt  <= 1;
                                tx_byte_cnt <= 0;
                                state <= SEND_DATA;
                            end if;
                        end if;

                    when RECEIVE_DATA =>
                        if scl_rising = '1' and bit_cnt < 8 then
                            bit_cnt <= bit_cnt + 1;
                        end if;
                        if scl_falling = '1' and bit_cnt = 8 then
                            state <= ACK_DATA;
                        end if;

                    when ACK_DATA =>
                        if scl_falling = '1' then
                            bit_cnt <= 0;
                            if rx_byte_cnt < N_BYTES-1 then
                                rx_byte_cnt <= rx_byte_cnt + 1;
                            end if;
                            state <= RECEIVE_DATA;
                        end if;

                    when SEND_DATA =>
                        if scl_falling = '1' then
                            if tx_bit_cnt = 8 then
                                state <= RX_ACK;
                            else
                                tx_bit_cnt <= tx_bit_cnt + 1;
                            end if;
                        end if;

                    when RX_ACK =>
                        if scl_rising = '1' then
                            master_ack <= not sda_sync;
                        end if;
                        if scl_falling = '1' then
                            if master_ack = '1'
                               and tx_byte_cnt < N_BYTES-1 then
                                tx_bit_cnt  <= 1;
                                tx_byte_cnt <= tx_byte_cnt + 1;
                                state       <= SEND_DATA;
                            else
                                state <= WAIT_STOP;
                            end if;
                        end if;

                    when WAIT_STOP =>
                        null;

                end case;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- RX_Control: shift in bits, assemble rx_bytes, pulse rx_valid.
    ------------------------------------------------------------------
    RX_Control : process(clk, rst)
    begin
        if rst = '1' then
            shift_reg   <= (others => '0');
            rx_wide     <= (others => '0');
            rx_valid    <= '0';
            rx_complete <= '0';
        elsif rising_edge(clk) then
            rx_valid    <= '0';
            rx_complete <= '0';
            if start_cond = '0' and stop_cond = '0' then
                if (state = RX_ADDR or state = RECEIVE_DATA)
                   and scl_rising = '1' and bit_cnt < 8 then
                    shift_reg <= shift_reg(6 downto 0) & sda_sync;
                end if;
                if state = RECEIVE_DATA
                   and scl_falling = '1' and bit_cnt = 8 then
                    for i in N_BYTES*8-1 downto 8 loop
                        rx_wide(i) <= rx_wide(i-8);
                    end loop;
                    rx_wide(7 downto 0) <= shift_reg;
                    rx_valid <= '1';
                    if rx_byte_cnt = N_BYTES-1 then
                        rx_complete <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- TX_Control: all SDA drive - ACKs and transmitted data bits.
    ------------------------------------------------------------------
    TX_Control : process(clk, rst)
    begin
        if rst = '1' then
            tx_wide <= (others => '0');
            sda_low <= '0';
        elsif rising_edge(clk) then
            if start_cond = '1' or stop_cond = '1' then
                sda_low <= '0';
            else
                case state is

                    when IDLE | WAIT_STOP =>
                        sda_low <= '0';

                    when RX_ADDR =>
                        if scl_falling = '1' and bit_cnt = 8
                           and addr_match = '1' then
                            sda_low <= '1';  -- address ACK
                        end if;

                    when ACK_ADDR =>
                        if scl_falling = '1' then
                            if rw_reg = '0' then
                                sda_low <= '0';
                            else
                                tx_wide <= tx_bytes;
                                sda_low <= not tx_bytes(N_BYTES*8-1);
                            end if;
                        end if;

                    when RECEIVE_DATA =>
                        if scl_falling = '1' and bit_cnt = 8 then
                            sda_low <= '1';  -- data ACK
                        end if;

                    when ACK_DATA =>
                        if scl_falling = '1' then
                            sda_low <= '0';
                        end if;

                    when SEND_DATA =>
                        if scl_falling = '1' then
                            if tx_bit_cnt = 8 then
                                sda_low <= '0';
                            else
                                for i in N_BYTES*8-1 downto 1 loop
                                    tx_wide(i) <= tx_wide(i-1);
                                end loop;
                                tx_wide(0) <= '0';
                                sda_low <= not tx_wide(N_BYTES*8-2);
                            end if;
                        end if;

                    when RX_ACK =>
                        if scl_falling = '1'
                           and master_ack = '1'
                           and tx_byte_cnt < N_BYTES-1 then
                            for i in N_BYTES*8-1 downto 1 loop
                                tx_wide(i) <= tx_wide(i-1);
                            end loop;
                            tx_wide(0) <= '0';
                            sda_low <= not tx_wide(N_BYTES*8-2);
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
