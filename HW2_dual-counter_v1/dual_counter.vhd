library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity dual_counter is
    Port (
        clk    : in  STD_LOGIC;
        rst    : in  STD_LOGIC;
        cnt1_o : out STD_LOGIC_VECTOR(3 downto 0);
        cnt2_o : out STD_LOGIC_VECTOR(7 downto 0);
        state  : out STD_LOGIC
    );
end dual_counter;

architecture Behavioral of dual_counter is

    signal cnt1 : STD_LOGIC_VECTOR(3 downto 0);
    signal cnt2 : STD_LOGIC_VECTOR(7 downto 0);

    type STATE_TYPE is (S0, S1);
    signal current_state : STATE_TYPE;

    constant cnt1_min : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    constant cnt1_max : STD_LOGIC_VECTOR(3 downto 0) := "1001";

    constant cnt2_min : STD_LOGIC_VECTOR(7 downto 0) := "00010001";
    constant cnt2_max : STD_LOGIC_VECTOR(7 downto 0) := "11111101";

begin

    FSM : process(clk, rst)
    begin
        if rst = '0' then
            current_state <= S0;

        elsif clk'event and clk = '1' then
            case current_state is

                when S0 =>
                    if cnt1 = cnt1_max then
                        current_state <= S1;
                    else
                        current_state <= S0;
                    end if;

                when S1 =>
                    if cnt2 = cnt2_min then
                        current_state <= S0;
                    else
                        current_state <= S1;
                    end if;

            end case;
        end if;
    end process;

    counter1 : process(clk, rst)
    begin
        if rst = '0' then
            cnt1 <= cnt1_min;

        elsif clk'event and clk = '1' then
            if current_state = S0 then
                if cnt1 < cnt1_max then
                    cnt1 <= cnt1 + 1;
                else
                    cnt1 <= cnt1_min;
                end if;
            end if;
        end if;
    end process;

    counter2 : process(clk, rst)
    begin
        if rst = '0' then
            cnt2 <= cnt2_max;

        elsif clk'event and clk = '1' then
            if current_state = S1 then
                if cnt2 > cnt2_min then
                    cnt2 <= cnt2 - 1;
                else
                    cnt2 <= cnt2_max;
                end if;
            end if;
        end if;
    end process;

    cnt1_o <= cnt1;
    cnt2_o <= cnt2;

    state <= '0' when current_state = S0 else '1';

end Behavioral;