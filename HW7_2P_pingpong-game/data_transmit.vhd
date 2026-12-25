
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
    -- Communication Controller
    --------------------------------------------------

    Communication_Control : process(clk, rst)
    begin

        if rst = '1' then

            state <= IDLE;

            drive_low <= '0';

            tx_frame <= "00000001";
            rx_frame <= (others => '0');

            tx_pending <= '0';

            bit_counter <= 0;
            bit_index <= 0;

            tx_done_reg <= '0';
            rx_valid_reg <= '0';
            tx_collision_reg <= '0';

            rx_sender_reg <= '0';
            rx_command_reg <= "000";
            rx_payload_reg <= "00";


        elsif rising_edge(clk) then

            tx_done_reg <= '0';
            rx_valid_reg <= '0';
            tx_collision_reg <= '0';


            --------------------------------------------------
            -- Latch TX Request
            --------------------------------------------------

            if tx_start = '1' and tx_pending = '0' then

                tx_pending <= '1';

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


            --------------------------------------------------
            -- Communication FSM
            --------------------------------------------------

            case state is


                --------------------------------------------------
                -- IDLE
                --------------------------------------------------

                when IDLE =>

                    drive_low <= '0';
                    bit_counter <= 0;

                    if tx_pending = '1' and data_in = '1' then

                        bit_index <= 7;
                        bit_counter <= 0;
                        state <= TX_BITS;

                        report "PLAYER " &
                            STD_LOGIC'image(PLAYER_SIDE) &
                            " START TRANSMISSION"
                            severity note;

                    elsif data_in = '0' then

                        bit_counter <= 0;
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


                    --------------------------------------------------
                    -- Right FPGA Arbitration
                    --------------------------------------------------

                    if bit_index = 6 and
                       PLAYER_SIDE = '1' and
                       bit_counter = HALF_BIT - 1 then

                        report "ARBITRATION CHECK: PLAYER_SIDE=" &
                            STD_LOGIC'image(PLAYER_SIDE) &
                            ", bit_index=" & integer'image(bit_index) &
                            ", bit_counter=" & integer'image(bit_counter) &
                            ", data_in=" & STD_LOGIC'image(data_in)
                            severity note;


                        if data_in = '0' then

                            --------------------------------------------------
                            -- Left FPGA Has Priority
                            --------------------------------------------------

                            report "COLLISION DETECTED BY RIGHT FPGA"
                                severity note;

                            drive_low <= '0';

                            tx_pending <= '0';

                            tx_collision_reg <= '1';

                            -- Left sender ID = 0

                            rx_frame(6) <= '0';

                            bit_index <= 5;
                            bit_counter <= 0;

                            state <= RX_BITS;


                        else

                            report "RIGHT FPGA DOES NOT DETECT COLLISION"
                                severity note;

                            bit_counter <= bit_counter + 1;

                        end if;


                    elsif bit_counter = CLKS_PER_BIT - 1 then

                        bit_counter <= 0;

                        if bit_index = 0 then

                            drive_low <= '0';

                            tx_pending <= '0';

                            tx_done_reg <= '1';

                            state <= IDLE;

                            report "PLAYER " &
                                STD_LOGIC'image(PLAYER_SIDE) &
                                " TRANSMISSION COMPLETED"
                                severity note;

                        else

                            bit_index <= bit_index - 1;

                            if tx_frame(bit_index - 1) = '0' then
                                drive_low <= '1';
                            else
                                drive_low <= '0';
                            end if;

                        end if;


                    else

                        bit_counter <= bit_counter + 1;

                        -- Keep current bit on DATA.

                        if tx_frame(bit_index) = '0' then
                            drive_low <= '1';
                        else
                            drive_low <= '0';
                        end if;

                    end if;


                --------------------------------------------------
                -- RX_START
                --------------------------------------------------

                when RX_START =>

                    drive_low <= '0';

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

                    drive_low <= '0';

                    if bit_counter = CLKS_PER_BIT - 1 then

                        bit_counter <= 0;

                        rx_frame(bit_index) <= data_in;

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

                    drive_low <= '0';

                    if bit_counter = CLKS_PER_BIT - 1 then

                        bit_counter <= 0;

                        if data_in = '1' then

                            rx_sender_reg <= rx_frame(6);

                            rx_command_reg <=
                                rx_frame(5 downto 3);

                            rx_payload_reg <=
                                rx_frame(2 downto 1);

                            rx_valid_reg <= '1';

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

                        state <= IDLE;

                    else

                        bit_counter <= bit_counter + 1;

                    end if;


                --------------------------------------------------
                -- DEFAULT
                --------------------------------------------------

                when others =>

                    state <= IDLE;
                    drive_low <= '0';
                    bit_counter <= 0;

            end case;

        end if;

    end process;

end Behavioral;
