library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity breathing_light is
    Generic (
        STEP_DIVIDER : positive := 1000000
        -- 1000000 for FPGA
        -- 1000 for simulation
    );
    Port (
        clk : in  STD_LOGIC;
        rst : in  STD_LOGIC;
        pwm : out STD_LOGIC
    );
end breathing_light;

architecture Behavioral of breathing_light is

    component dual_counter
        Port (
            clk    : in  STD_LOGIC;
            rst    : in  STD_LOGIC;
            up1    : in  STD_LOGIC_VECTOR(7 downto 0);
            up2    : in  STD_LOGIC_VECTOR(7 downto 0);
            count1 : out STD_LOGIC_VECTOR(7 downto 0);
            count2 : out STD_LOGIC_VECTOR(7 downto 0);
            pwm    : out STD_LOGIC
        );
    end component;

    signal UB1 : STD_LOGIC_VECTOR(7 downto 0);
    signal UB2 : STD_LOGIC_VECTOR(7 downto 0);

    signal cnt1 : STD_LOGIC_VECTOR(7 downto 0);
    signal cnt2 : STD_LOGIC_VECTOR(7 downto 0);

    type STATE_TYPE is (DK, BR);
    signal state : STATE_TYPE := DK;

    constant MAX : STD_LOGIC_VECTOR(7 downto 0)
        := "11111111";

    signal pwm_t : STD_LOGIC;

    -- Clock divider
    signal divider_cnt :
        integer range 0 to STEP_DIVIDER - 1 := 0;

    signal step_tick : STD_LOGIC := '0';

begin

    pwm <= pwm_t;

    --------------------------------------------------
    -- HW1: PWM generator
    --------------------------------------------------
    U1 : dual_counter
        port map (
            clk    => clk,
            rst    => rst,
            up1    => UB1,
            up2    => UB2,
            count1 => cnt1,
            count2 => cnt2,
            pwm    => pwm_t
        );

    --------------------------------------------------
    -- Clock divider
    --------------------------------------------------
    clock_divider : process(clk, rst)
    begin
        if rst = '1' then
            divider_cnt <= 0;
            step_tick <= '0';

        elsif rising_edge(clk) then

            if divider_cnt = STEP_DIVIDER - 1 then
                divider_cnt <= 0;
                step_tick <= '1';
            else
                divider_cnt <= divider_cnt + 1;
                step_tick <= '0';
            end if;

        end if;
    end process clock_divider;

    --------------------------------------------------
    -- FSM: DK -> BR -> DK
    --------------------------------------------------
    FSM_top : process(clk, rst)
    begin
        if rst = '1' then
            state <= DK;

        elsif rising_edge(clk) then

            case state is

                when DK =>
                    if UB1 = "00000000" then
                        state <= BR;
                    end if;

                when BR =>
                    if UB1 = "11111111" then
                        state <= DK;
                    end if;

            end case;

        end if;
    end process FSM_top;

    --------------------------------------------------
    -- Upper_bound1: Brightness control
    -- DK: Decrease
    -- BR: Increase
    --------------------------------------------------
    Upper_bound1 : process(clk, rst)
    begin
        if rst = '1' then
            UB1 <= "11111111";

        elsif rising_edge(clk) then

            if step_tick = '1' then

                case state is

                    when DK =>
                        if UB1 > "00000000" then
                            UB1 <= UB1 - 1;
                        end if;

                    when BR =>
                        if UB1 < "11111111" then
                            UB1 <= UB1 + 1;
                        end if;

                end case;

            end if;

        end if;
    end process Upper_bound1;

    --------------------------------------------------
    -- Upper_bound2: Reverse brightness control
    --------------------------------------------------
    Upper_bound2 : process(clk, rst)
    begin
        if rst = '1' then
            UB2 <= "00000000";

        elsif rising_edge(clk) then

            if step_tick = '1' then

                case state is

                    when DK =>
                        if UB2 < MAX then
                            UB2 <= UB2 + 1;
                        end if;

                    when BR =>
                        if UB2 > "00000000" then
                            UB2 <= UB2 - 1;
                        end if;

                end case;

            end if;

        end if;
    end process Upper_bound2;

end Behavioral;