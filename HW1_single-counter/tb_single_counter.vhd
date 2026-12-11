
------------------------------------------------------------
-- Testbench for Single Counter
------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_single_counter is
end tb_single_counter;

architecture Behavioral of tb_single_counter is

    --------------------------------------------------
    -- Component Declaration
    --------------------------------------------------

    component single_counter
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
    end component;


    --------------------------------------------------
    -- Input Signals
    --------------------------------------------------

    signal clk_tb   : STD_LOGIC := '0';
    signal rst_tb   : STD_LOGIC := '1';
    signal pause_tb : STD_LOGIC := '0';


    --------------------------------------------------
    -- Output Signals
    --------------------------------------------------

    signal count1_tb : STD_LOGIC_VECTOR (3 downto 0);
    signal count2_tb : STD_LOGIC_VECTOR (7 downto 0);
    signal state_tb  : STD_LOGIC;
    signal led_tb    : STD_LOGIC_VECTOR (7 downto 0);


    --------------------------------------------------
    -- Clock Period
    --------------------------------------------------

    constant CLOCK_PERIOD : time := 10 ns;


begin

    --------------------------------------------------
    -- Device Under Test (DUT)
    --------------------------------------------------

    uut : single_counter
        generic map (
            DIV_MAX => 9
        )
        port map (
            clk    => clk_tb,
            rst    => rst_tb,
            pause  => pause_tb,

            count1 => count1_tb,
            count2 => count2_tb,
            state  => state_tb,
            led    => led_tb
        );


    --------------------------------------------------
    -- Clock Generation
    -- 100 MHz / 10 ns
    --------------------------------------------------

    clk_process : process
    begin
        while true loop

            clk_tb <= '0';
            wait for CLOCK_PERIOD / 2;

            clk_tb <= '1';
            wait for CLOCK_PERIOD / 2;

        end loop;
    end process;


    --------------------------------------------------
    -- Reset and Simulation Process
    --------------------------------------------------

    stim_process : process
    begin

        --------------------------------------------------
        -- Test 1: Initial Reset
        --------------------------------------------------

        rst_tb   <= '1';
        pause_tb <= '0';

        wait for 40 ns;

        rst_tb <= '0';


        --------------------------------------------------
        -- Test 2: State A Normal Counting
        -- Counter 1: 0 -> 9
        --------------------------------------------------

        wait for 1100 ns;


        --------------------------------------------------
        -- Test 3: Pause in State A
        --------------------------------------------------

        pause_tb <= '1';

        wait for 300 ns;


        --------------------------------------------------
        -- Test 4: Resume Counting
        --------------------------------------------------

        pause_tb <= '0';

        wait for 1200 ns;


        --------------------------------------------------
        -- Test 5: State B Normal Counting
        -- Counter 2: 128 -> 16
        --------------------------------------------------

        wait for 1500 ns;


        --------------------------------------------------
        -- Test 6: Pause in State B
        --------------------------------------------------

        pause_tb <= '1';

        wait for 300 ns;


        --------------------------------------------------
        -- Test 7: Resume Counting
        --------------------------------------------------

        pause_tb <= '0';

        wait for 2500 ns;


        --------------------------------------------------
        -- Test 8: Reset During Counting
        --------------------------------------------------

        rst_tb <= '1';

        wait for 20 ns;

        rst_tb <= '0';


        --------------------------------------------------
        -- Test 9: Restart Counting
        --------------------------------------------------

        pause_tb <= '0';

        wait for 2000 ns;


        --------------------------------------------------
        -- End Simulation
        --------------------------------------------------

        wait;

    end process;

end Behavioral;
