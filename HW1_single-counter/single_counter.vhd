
------------------------------------------------------------
-- Single counter
-- Reset       : SW7
-- Pause/Start : SW6
-- State A     : 0 -> 9
-- State B     : 128 -> 16
------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity single_counter is
    Generic (
        DIV_MAX : integer := 24_999_999
    );
    Port (
        clk    : in  STD_LOGIC;
        rst    : in  STD_LOGIC;
        pause  : in  STD_LOGIC;

        count1 : out STD_LOGIC_VECTOR (3 downto 0);
        count2 : out STD_LOGIC_VECTOR (7 downto 0);
        state  : out STD_LOGIC;

        led    : out STD_LOGIC_VECTOR (7 downto 0)
    );
end single_counter;

architecture Behavioral of single_counter is

    --------------------------------------------------
    -- Internal Signals
    --------------------------------------------------

    signal div_cnt       : integer range 0 to DIV_MAX := 0;
    signal tick_025s     : STD_LOGIC := '0';

    signal count1_t      : STD_LOGIC_VECTOR (3 downto 0);
    signal count2_t      : STD_LOGIC_VECTOR (7 downto 0);

    signal led_t         : STD_LOGIC_VECTOR (7 downto 0);

    type STATE_TYPE is (A, B);
    signal current_state : STATE_TYPE;

    --------------------------------------------------
    -- Counter Limits
    --------------------------------------------------

    constant COUNT1_MIN : STD_LOGIC_VECTOR (3 downto 0) := "0000";
    constant COUNT1_MAX : STD_LOGIC_VECTOR (3 downto 0) := "1001";

    constant COUNT2_MIN : STD_LOGIC_VECTOR (7 downto 0) := "00010000";
    constant COUNT2_MAX : STD_LOGIC_VECTOR (7 downto 0) := "10000000";

begin

    --------------------------------------------------
    -- Output Assignment
    --------------------------------------------------

    count1 <= count1_t;
    count2 <= count2_t;

    state <= '0' when current_state = A else '1';

    led <= led_t;


    --------------------------------------------------
    -- Clock Divider
    --------------------------------------------------

    clock_divider : process(clk, rst)
    begin
        if rst = '1' then
            div_cnt   <= 0;
            tick_025s <= '0';

        elsif rising_edge(clk) then

            if div_cnt = DIV_MAX then
                div_cnt   <= 0;
                tick_025s <= '1';
            else
                div_cnt   <= div_cnt + 1;
                tick_025s <= '0';
            end if;

        end if;
    end process;


    --------------------------------------------------
    -- FSM Process
    -- State A -> State B
    -- State B -> State A
    --------------------------------------------------

    FSM : process(clk, rst)
    begin
        if rst = '1' then
            current_state <= A;

        elsif rising_edge(clk) then

            if pause = '0' then

                if tick_025s = '1' then

                    case current_state is

                        when A =>

                            if count1_t = COUNT1_MAX then
                                current_state <= B;
                            end if;

                        when B =>

                            if count2_t = COUNT2_MIN then
                                current_state <= A;
                            end if;

                    end case;

                end if;

            end if;

        end if;
    end process;


    --------------------------------------------------
    -- Counter Process
    -- State A : 0 -> 9
    -- State B : 128 -> 16
    --------------------------------------------------

    counter : process(clk, rst)
    begin
        if rst = '1' then
            count1_t <= COUNT1_MIN;
            count2_t <= COUNT2_MAX;

        elsif rising_edge(clk) then

            if pause = '0' then

                if tick_025s = '1' then

                    case current_state is

                        when A =>

                            count2_t <= COUNT2_MAX;

                            if count1_t < COUNT1_MAX then
                                count1_t <= count1_t + 1;
                            else
                                count1_t <= COUNT1_MIN;
                            end if;

                        when B =>

                            count1_t <= COUNT1_MIN;

                            if count2_t > COUNT2_MIN then
                                count2_t <= count2_t - 1;
                            else
                                count2_t <= COUNT2_MAX;
                            end if;

                    end case;

                end if;

            end if;

        end if;
    end process;


    --------------------------------------------------
    -- LED Display Process
    -- State A : Display count1
    -- State B : Display count2
    --------------------------------------------------

    LED_Display : process(current_state, count1_t, count2_t)
    begin

        case current_state is

            when A =>
                led_t <= "0000" & count1_t;

            when B =>
                led_t <= count2_t;

        end case;

    end process;

end Behavioral;
