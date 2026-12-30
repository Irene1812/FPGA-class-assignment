
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity data_transmit is
    Generic (
        PLAYER_SIDE  : STD_LOGIC := '0';
        CLKS_PER_BIT : positive := 32
    );
    Port (
        clk          : in    STD_LOGIC;
        rst          : in    STD_LOGIC;

        tx_start     : in    STD_LOGIC;
        tx_command   : in    STD_LOGIC_VECTOR(2 downto 0);
        tx_payload   : in    STD_LOGIC_VECTOR(1 downto 0);
        tx_busy      : out   STD_LOGIC;
        tx_done      : out   STD_LOGIC;
        tx_collision : out   STD_LOGIC;

        rx_valid     : out   STD_LOGIC;
        rx_sender    : out   STD_LOGIC;
        rx_command   : out   STD_LOGIC_VECTOR(2 downto 0);
        rx_payload   : out   STD_LOGIC_VECTOR(1 downto 0);

        DATA         : inout STD_LOGIC
    );
end data_transmit;


architecture Behavioral of data_transmit is

    --------------------------------------------------
    -- State Declaration
    --------------------------------------------------

    type state_type is (
        IDLE,
        TX_BITS,
        RX_START,
        RX_BITS,
        RX_STOP
    );

    signal state : state_type := IDLE;

    --------------------------------------------------
    -- Communication Parameters
    --------------------------------------------------

    constant HALF_BIT : positive := CLKS_PER_BIT / 2;

    --------------------------------------------------
    -- DATA Bus Signals
    --------------------------------------------------

    signal drive_low : STD_LOGIC := '0';

    signal data_sync1 : STD_LOGIC := '1';
    signal data_sync2 : STD_LOGIC := '1';
    signal data_in    : STD_LOGIC := '1';

    --------------------------------------------------
    -- TX / RX Frame
    --------------------------------------------------

    signal tx_frame : STD_LOGIC_VECTOR(7 downto 0)
                    := "00000001";

    signal rx_frame : STD_LOGIC_VECTOR(7 downto 0)
                    := (others => '0');

    signal tx_pending : STD_LOGIC := '0';

    --------------------------------------------------
    -- Bit Control
    --------------------------------------------------

    signal bit_counter :
        integer range 0 to CLKS_PER_BIT-1 := 0;

    signal bit_index :
        integer range 0 to 7 := 0;

    --------------------------------------------------
    -- Output Registers
    --------------------------------------------------

    signal tx_done_reg      : STD_LOGIC := '0';
    signal rx_valid_reg     : STD_LOGIC := '0';
    signal tx_collision_reg : STD_LOGIC := '0';

    signal rx_sender_reg : STD_LOGIC := '0';

    signal rx_command_reg :
        STD_LOGIC_VECTOR(2 downto 0) := "000";

    signal rx_payload_reg :
        STD_LOGIC_VECTOR(1 downto 0) := "00";

    --------------------------------------------------
    -- Communication Events
    -- Combinational decode of the current FSM state.
    -- The clocked processes below sample these events
    -- on the same clock edge as the original design.
    --------------------------------------------------

    signal tx_request_accept : STD_LOGIC := '0';
    signal tx_begin          : STD_LOGIC := '0';

    signal arbitration_check : STD_LOGIC := '0';
    signal collision_detected : STD_LOGIC := '0';

    signal tx_bit_done       : STD_LOGIC := '0';
    signal tx_complete       : STD_LOGIC := '0';
    signal tx_pending_clear  : STD_LOGIC := '0';

    signal rx_sample         : STD_LOGIC := '0';
    signal rx_stop_done      : STD_LOGIC := '0';
    signal rx_frame_valid    : STD_LOGIC := '0';

begin

    --------------------------------------------------
    -- Parameter Check
    --------------------------------------------------

    assert CLKS_PER_BIT >= 8
        report "CLKS_PER_BIT must be at least 8"
        severity failure;

    assert (CLKS_PER_BIT mod 2) = 0
        report "CLKS_PER_BIT must be an even number"
        severity failure;


    --------------------------------------------------
    -- Open-drain DATA Bus
    --------------------------------------------------

    DATA <= '0' when drive_low = '1' else 'Z';

    data_in <= to_X01(data_sync2);


    --------------------------------------------------
    -- Output Signals
    --------------------------------------------------

    tx_busy <= '1' when
        tx_pending = '1' or state = TX_BITS
        else '0';

    tx_done <= tx_done_reg;
    tx_collision <= tx_collision_reg;

    rx_valid <= rx_valid_reg;
    rx_sender <= rx_sender_reg;
    rx_command <= rx_command_reg;
    rx_payload <= rx_payload_reg;


    --------------------------------------------------
    -- Communication Event Decode
    -- These are combinational signals, not registers.
    -- They describe what the current state will do on
    -- the next rising clock edge.
    --------------------------------------------------

    tx_request_accept <= '1' when
        tx_start = '1' and tx_pending = '0'
        else '0';

    tx_begin <= '1' when
        state = IDLE and
        tx_pending = '1' and
        data_in = '1'
        else '0';

    arbitration_check <= '1' when
        state = TX_BITS and
        bit_index = 6 and
        PLAYER_SIDE = '1' and
        bit_counter = HALF_BIT - 1
        else '0';

    collision_detected <= '1' when
        arbitration_check = '1' and data_in = '0'
        else '0';

    tx_bit_done <= '1' when
        state = TX_BITS and
        arbitration_check = '0' and
        bit_counter = CLKS_PER_BIT - 1
        else '0';

    tx_complete <= '1' when
        tx_bit_done = '1' and bit_index = 0
        else '0';

    tx_pending_clear <=
        collision_detected or tx_complete;

    rx_sample <= '1' when
        state = RX_BITS and
        bit_counter = CLKS_PER_BIT - 1
        else '0';

    rx_stop_done <= '1' when
        state = RX_STOP and
        bit_counter = CLKS_PER_BIT - 1
        else '0';

    rx_frame_valid <= '1' when
        rx_stop_done = '1' and data_in = '1'
        else '0';


    --------------------------------------------------
    -- DATA Synchronizer
    --------------------------------------------------

    DATA_Synchronizer : process(clk, rst)
    begin

        if rst = '1' then

            data_sync1 <= '1';
            data_sync2 <= '1';

        elsif rising_edge(clk) then

            data_sync1 <= DATA;
            data_sync2 <= data_sync1;

        end if;

    end process;


    --------------------------------------------------
    -- TX Control
    -- Main TX structure: request/frame, DATA drive
    -- and tx_done/tx_collision status pulses.
    --------------------------------------------------

    TX_Control : process(clk, rst)
    begin

        if rst = '1' then

            tx_frame <= "00000001";
            tx_pending <= '0';
            drive_low <= '0';
            tx_done_reg <= '0';
            tx_collision_reg <= '0';

        elsif rising_edge(clk) then

            --------------------------------------------------
            -- Latch TX request and frame
            --------------------------------------------------

            if tx_request_accept = '1' then

                tx_frame <=
                    '0' &
                    PLAYER_SIDE &
                    tx_command &
                    tx_payload &
                    '1';

                report "PLAYER " &
                    STD_LOGIC'image(PLAYER_SIDE) &
                    " RECEIVED TX START REQUEST"
                    severity note;

            end if;

            -- Completion/collision clears the request.
            -- This has priority over accepting a new one,
            -- matching the original single process.
            if tx_pending_clear = '1' then
                tx_pending <= '0';
            elsif tx_request_accept = '1' then
                tx_pending <= '1';
            end if;


            --------------------------------------------------
            -- Open-drain DATA drive
            -- drive_low = '1' pulls DATA to '0'; otherwise
            -- DATA is released to the external pull-up.
            --------------------------------------------------

            if state /= TX_BITS or
               collision_detected = '1' or
               tx_complete = '1' then

                drive_low <= '0';

            elsif arbitration_check = '1' then

                -- No collision: keep the current sender
                -- bit on DATA for this clock cycle.
                drive_low <= drive_low;

            elsif tx_bit_done = '1' then

                -- Move to the next TX bit. tx_complete
                -- was handled above, so bit_index > 0.
                if tx_frame(bit_index - 1) = '0' then
                    drive_low <= '1';
                else
                    drive_low <= '0';
                end if;

            else

                -- Keep the current TX bit on DATA.
                if tx_frame(bit_index) = '0' then
                    drive_low <= '1';
                else
                    drive_low <= '0';
                end if;

            end if;


            --------------------------------------------------
            -- TX status pulses
            --------------------------------------------------

            tx_done_reg <= tx_complete;
            tx_collision_reg <= collision_detected;

        end if;

    end process;


    --------------------------------------------------
    -- Communication FSM
    -- Owns only state, bit_counter and bit_index.
    -- TX_Control and RX_Control react to the
    -- decoded events above on the same clock edge.
    --------------------------------------------------

    Communication_FSM : process(clk, rst)
    begin

        if rst = '1' then

            state <= IDLE;
            bit_counter <= 0;
            bit_index <= 0;

        elsif rising_edge(clk) then

            case state is


                --------------------------------------------------
                -- IDLE
                --------------------------------------------------

                when IDLE =>

                    bit_counter <= 0;

                    if tx_begin = '1' then

                        bit_index <= 7;
                        state <= TX_BITS;

                        report "PLAYER " &
                            STD_LOGIC'image(PLAYER_SIDE) &
                            " START TRANSMISSION"
                            severity note;

                    elsif data_in = '0' then

                        state <= RX_START;

                        report "PLAYER " &
                            STD_LOGIC'image(PLAYER_SIDE) &
                            " DETECTED START BIT"
                            severity note;

                    end if;


                --------------------------------------------------
                -- TX_BITS
                --------------------------------------------------

                when TX_BITS =>

                    if arbitration_check = '1' then

                        report "ARBITRATION CHECK: PLAYER_SIDE=" &
                            STD_LOGIC'image(PLAYER_SIDE) &
                            ", bit_index=" & integer'image(bit_index) &
                            ", bit_counter=" & integer'image(bit_counter) &
                            ", data_in=" & STD_LOGIC'image(data_in)
                            severity note;

                        if collision_detected = '1' then

                            -- Left FPGA has priority.
                            -- Continue receiving the left frame
                            -- from bit 5; RX_Control stores sender bit 6 as '0'.
                            report "COLLISION DETECTED BY RIGHT FPGA"
                                severity note;

                            bit_index <= 5;
                            bit_counter <= 0;
                            state <= RX_BITS;

                        else

                            report "RIGHT FPGA DOES NOT DETECT COLLISION"
                                severity note;

                            bit_counter <= bit_counter + 1;

                        end if;

                    elsif tx_bit_done = '1' then

                        bit_counter <= 0;

                        if bit_index = 0 then

                            state <= IDLE;

                            report "PLAYER " &
                                STD_LOGIC'image(PLAYER_SIDE) &
                                " TRANSMISSION COMPLETED"
                                severity note;

                        else

                            bit_index <= bit_index - 1;

                        end if;

                    else

                        bit_counter <= bit_counter + 1;

                    end if;


                --------------------------------------------------
                -- RX_START
                --------------------------------------------------

                when RX_START =>

                    if bit_counter = HALF_BIT - 4 then

                        bit_counter <= 0;

                        if data_in = '0' then

                            bit_index <= 6;
                            state <= RX_BITS;

                        else

                            state <= IDLE;

                        end if;

                    else

                        bit_counter <= bit_counter + 1;

                    end if;


                --------------------------------------------------
                -- RX_BITS
                --------------------------------------------------

                when RX_BITS =>

                    if rx_sample = '1' then

                        bit_counter <= 0;

                        if bit_index = 1 then
                            state <= RX_STOP;
                        else
                            bit_index <= bit_index - 1;
                        end if;

                    else

                        bit_counter <= bit_counter + 1;

                    end if;


                --------------------------------------------------
                -- RX_STOP
                --------------------------------------------------

                when RX_STOP =>

                    if rx_stop_done = '1' then

                        bit_counter <= 0;
                        state <= IDLE;

                        if data_in = '1' then

                            report "PLAYER " &
                                STD_LOGIC'image(PLAYER_SIDE) &
                                " RECEIVED VALID FRAME"
                                severity note;

                        else

                            report "PLAYER " &
                                STD_LOGIC'image(PLAYER_SIDE) &
                                " RECEIVED INVALID STOP BIT"
                                severity note;

                        end if;

                    else

                        bit_counter <= bit_counter + 1;

                    end if;


                --------------------------------------------------
                -- DEFAULT
                --------------------------------------------------

                when others =>

                    state <= IDLE;
                    bit_counter <= 0;

            end case;

        end if;

    end process;


    --------------------------------------------------
    -- RX Control
    -- Main RX structure: frame sampling and decoded
    -- rx_valid/sender/command/payload outputs.
    --------------------------------------------------

    RX_Control : process(clk, rst)
    begin

        if rst = '1' then

            rx_frame <= (others => '0');
            rx_valid_reg <= '0';
            rx_sender_reg <= '0';
            rx_command_reg <= "000";
            rx_payload_reg <= "00";

        elsif rising_edge(clk) then

            --------------------------------------------------
            -- Sample RX frame bits
            --------------------------------------------------

            if collision_detected = '1' then

                -- The left FPGA won arbitration, so its
                -- sender bit is known to be '0'.
                rx_frame(6) <= '0';

            elsif rx_sample = '1' then

                rx_frame(bit_index) <= data_in;

            end if;


            --------------------------------------------------
            -- Decoded RX output
            --------------------------------------------------

            rx_valid_reg <= rx_frame_valid;

            if rx_frame_valid = '1' then

                rx_sender_reg <= rx_frame(6);

                rx_command_reg <=
                    rx_frame(5 downto 3);

                rx_payload_reg <=
                    rx_frame(2 downto 1);

            end if;

        end if;

    end process;

end Behavioral;
