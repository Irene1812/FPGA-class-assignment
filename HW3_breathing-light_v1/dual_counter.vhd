library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity dual_counter is
    Port (
        clk    : in  STD_LOGIC;
        rst    : in  STD_LOGIC;
        up1    : in  STD_LOGIC_VECTOR(7 downto 0);
        up2    : in  STD_LOGIC_VECTOR(7 downto 0);
        count1 : out STD_LOGIC_VECTOR(7 downto 0);
        count2 : out STD_LOGIC_VECTOR(7 downto 0);
        pwm    : out STD_LOGIC
    );
end dual_counter;

architecture Behavioral of dual_counter is

    type STATE_TYPE is (LOW_STATE, HIGH_STATE);
    signal state : STATE_TYPE := LOW_STATE;

    signal count1_t : STD_LOGIC_VECTOR(7 downto 0)
        := "00000000";

    signal count2_t : STD_LOGIC_VECTOR(7 downto 0)
        := "00000000";

    signal pwm_t : STD_LOGIC;

begin

    count1 <= count1_t;
    count2 <= count2_t;

    --------------------------------------------------
    -- PWM output
    --------------------------------------------------
    pwm_t <= '0' when up1 = "00000000" else
             '1' when up1 = "11111111" else
             '0' when state = LOW_STATE else
             '1';

    pwm <= pwm_t;

    --------------------------------------------------
    -- FSM process
    --------------------------------------------------
    FSM_process : process(clk, rst)
    begin
        if rst = '1' then
            state <= LOW_STATE;

        elsif rising_edge(clk) then

            if up1 = "00000000" then
                state <= LOW_STATE;

            elsif up2 = "00000000" then
                state <= HIGH_STATE;

            else
                case state is

                    when LOW_STATE =>
                        if count1_t >= (up2 - 1) then
                            state <= HIGH_STATE;
                        end if;

                    when HIGH_STATE =>
                        if count2_t >= (up1 - 1) then
                            state <= LOW_STATE;
                        end if;

                end case;
            end if;

        end if;
    end process FSM_process;

    --------------------------------------------------
    -- Counter1 process
    --------------------------------------------------
    Counter1_process : process(clk, rst)
    begin
        if rst = '1' then
            count1_t <= "00000000";

        elsif rising_edge(clk) then

            if state = LOW_STATE and
               up1 /= "00000000" and
               up2 /= "00000000" then

                if count1_t >= (up2 - 1) then
                    count1_t <= "00000000";
                else
                    count1_t <= count1_t + 1;
                end if;

            else
                count1_t <= "00000000";
            end if;

        end if;
    end process Counter1_process;

    --------------------------------------------------
    -- Counter2 process
    --------------------------------------------------
    Counter2_process : process(clk, rst)
    begin
        if rst = '1' then
            count2_t <= "00000000";

        elsif rising_edge(clk) then

            if state = HIGH_STATE and
               up1 /= "00000000" and
               up2 /= "00000000" then

                if count2_t >= (up1 - 1) then
                    count2_t <= "00000000";
                else
                    count2_t <= count2_t + 1;
                end if;

            else
                count2_t <= "00000000";
            end if;

        end if;
    end process Counter2_process;

end Behavioral;