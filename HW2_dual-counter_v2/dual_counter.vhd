-----------------------------------------------
-- Dula counter + speed select (³t²v¤Á´«)
-- Reset        : SW7 
-- Speed select : SW6 ('0': slow, '1': fast) 
-----------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity dual_counter is
	Generic (
        DIV_SLOW : natural := 99_999_999; -- 1 Hz @ 100 MHz
        DIV_FAST : natural := 24_999_999  -- 4 Hz @ 100 MHz
    );
    Port (
        clk       : in  STD_LOGIC;
        rst       : in  STD_LOGIC;
        speed_sel : in  STD_LOGIC; -- '0': 1 Hz (slow), '1': 4 Hz (fast)
        cnt1_o    : out STD_LOGIC_VECTOR(3 downto 0);
        cnt2_o    : out STD_LOGIC_VECTOR(3 downto 0);
        state     : out STD_LOGIC
    );
end dual_counter;

architecture Behavioral of dual_counter is

    constant MIN  : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    constant MAX  : STD_LOGIC_VECTOR(3 downto 0) := "1001";

    type STATE_TYPE is (S0, S1);
    signal current_state : STATE_TYPE := S0;

    signal div_cnt : integer range 0 to DIV_SLOW := 0;
    signal tick_en : STD_LOGIC := '0';
    signal cnt1    : STD_LOGIC_VECTOR(3 downto 0) := MIN;
    signal cnt2    : STD_LOGIC_VECTOR(3 downto 0) := MAX;

begin

    -- change speed according to speed_sel
    clk_divider : process(clk, rst)
        variable div_lim : integer;
    begin
	
        if rst = '1' then
            div_cnt <= 0;
            tick_en <= '0';
			
        elsif rising_edge(clk) then
		
            if speed_sel = '1' then
                div_lim := DIV_FAST;
            else
                div_lim := DIV_SLOW;
            end if;

            if div_cnt >= div_lim then
                div_cnt <= 0;
                tick_en <= '1';
            else
                div_cnt <= div_cnt + 1;
                tick_en <= '0';
            end if;
			
        end if;
    end process;

	FSM : process(clk, rst)
    begin
	
        if rst = '1' then
            current_state <= S0;
			
        elsif rising_edge(clk) and tick_en = '1' then
            case current_state is
			
                when S0 =>
                    if cnt1 = MAX then
                        current_state <= S1;
                    else
                        current_state <= S0;
                    end if;

                when S1 =>
                    if cnt2 = MIN then
                        current_state <= S0;
                    else
                        current_state <= S1;
                    end if;
					
            end case;
        end if;
    end process;

    -- Counter 1¡G from 0000 to 1001 when S0
    counter1 : process(clk, rst)
    begin
	
        if rst = '1' then
            cnt1 <= MIN;
			
        elsif rising_edge(clk) and tick_en = '1' and current_state = S0 then
		
            if cnt1 < MAX then
                cnt1 <= cnt1 + 1;
            else
                cnt1 <= MIN;
            end if;
			
        end if;
    end process;

    -- Counter 2¡G from 1001 to 0000 when S1
    counter2 : process(clk, rst)
    begin
	
        if rst = '1' then
            cnt2 <= MAX;
			
        elsif rising_edge(clk) and tick_en = '1' and current_state = S1 then
            if cnt2 > MIN then
                cnt2 <= cnt2 - 1;
            else
                cnt2 <= MAX;
            end if;
			
        end if;
    end process;

    cnt1_o <= cnt1;
    cnt2_o <= cnt2;
    state  <= '0' when current_state = S0 else '1';

end Behavioral;