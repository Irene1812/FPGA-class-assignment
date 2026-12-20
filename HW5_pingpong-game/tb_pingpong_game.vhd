library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top_pingpong_game is
end tb_top_pingpong_game;

architecture Behavioral of tb_top_pingpong_game is

    --------------------------------------------------
    -- Input Signals
    --------------------------------------------------
    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '0';
	signal start_btn : STD_LOGIC := '0';

    signal left_hit  : STD_LOGIC := '0';
    signal right_hit : STD_LOGIC := '0';

    --------------------------------------------------
    -- Output Signals
    --------------------------------------------------
    signal led : STD_LOGIC_VECTOR(7 downto 0);

    --------------------------------------------------
    -- Clock Setting
    --------------------------------------------------
    constant CLK_PERIOD : time := 10 ns;

begin

    --------------------------------------------------
    -- UUT
    --------------------------------------------------
    UUT: entity work.top_pingpong_game

        generic map (
            MOVE_DIVIDER       => 10,
            DEBOUNCE_TIME      => 3,
            SCORE_DISPLAY_TIME => 20
        )

        port map (
            clk       => clk,
            rst       => rst,
			start_btn => start_btn,
            left_hit  => left_hit,
            right_hit => right_hit,
            led       => led
        );

    --------------------------------------------------
    -- Clock Generator
    --------------------------------------------------
    clk <= not clk after CLK_PERIOD / 2;

    --------------------------------------------------
    -- Test Process (event-driven)
    -- Buttons are pressed when the ball LED actually
    -- reaches the wanted position, instead of after
    -- fixed delays, so the stimulus cannot drift out
    -- of phase with the free-running move divider.
    -- Generics: ball step = 100 ns, debounce = 30 ns,
    -- score display = 200 ns.
    --------------------------------------------------
    process

        procedure press(signal btn : out STD_LOGIC) is
        begin
            btn <= '1';
            wait for 60 ns;
            btn <= '0';
            wait for 60 ns;
        end procedure;

    begin

        --------------------------------------------------
        -- 1. Reset (active-low) and start
        --------------------------------------------------
        rst       <= '0';
        start_btn <= '0';
        left_hit  <= '0';
        right_hit <= '0';
        wait for 100 ns;

        rst <= '1';
        wait for 100 ns;

        press(start_btn);

        --------------------------------------------------
        -- 2. Right player hits at LED7 -> ball moves left
        --------------------------------------------------
        wait until led = "10000000" for 3 us;
        assert led = "10000000"
            report "ERROR: Ball did not reach LED7"
            severity error;
        press(right_hit);

        --------------------------------------------------
        -- 3. Left player hits at LED0 -> ball moves right
        --------------------------------------------------
        wait until led = "00000001" for 3 us;
        assert led = "00000001"
            report "ERROR: Ball did not return to LED0"
            severity error;
        press(left_hit);

        --------------------------------------------------
        -- 4. Left player presses too early (ball at LED2)
        --    Right scores: R1 L0, right serves next
        --------------------------------------------------
        wait until led = "00000100" for 3 us;
        press(left_hit);
        assert led = "00010000"
            report "ERROR: Right player should have 1 point"
            severity error;

        --------------------------------------------------
        -- 5. Right player presses too early (ball at LED5)
        --    Left scores: R1 L1, left serves next
        --------------------------------------------------
        wait until led = "10000000" for 3 us;
        wait until led = "00100000" for 3 us;
        press(right_hit);
        assert led = "00010001"
            report "ERROR: Left player should have 1 point"
            severity error;

        --------------------------------------------------
        -- 6. Right player misses at LED7
        --    Left scores: R1 L2, left serves next
        --------------------------------------------------
        wait until led = "10000000" for 3 us;
        wait until led = "00010010" for 2 us;
        assert led = "00010010"
            report "ERROR: Left player should have 2 points"
            severity error;

        --------------------------------------------------
        -- 7. Left player presses too early again
        --    Right scores: R2 L2, right serves next
        --------------------------------------------------
        wait until led = "00000100" for 3 us;
        press(left_hit);
        assert led = "00100010"
            report "ERROR: Score should be R2 L2"
            severity error;

        --------------------------------------------------
        -- 8. Left player misses at LED0
        --    Right scores: R3 L2 (final)
        --------------------------------------------------
        wait until led = "00000001" for 3 us;
        wait until led = "00110010" for 2 us;
        assert led = "00110010"
            report "ERROR: Final LED score is incorrect"
            severity error;

        report "Simulation Finished Successfully"
            severity note;

        wait;

    end process;

    --------------------------------------------------
    -- LED Monitor (simulation only)
    -- Prints every led change to the Tcl Console.
    -- One LED on  -> ball position (LED0..LED7)
    -- Otherwise   -> score display / no LED on
    --------------------------------------------------
    LED_Monitor : process(led)
        variable bits  : string(1 to 8);
        variable pos   : integer;
        variable count : integer;
    begin
        pos   := -1;
        count := 0;

        for i in 7 downto 0 loop
            if led(i) = '1' then
                bits(8 - i) := '1';
                pos         := i;
                count       := count + 1;
            elsif led(i) = '0' then
                bits(8 - i) := '0';
            else
                bits(8 - i) := 'U';
            end if;
        end loop;

        assert not (now > 0 ns and led = "00000000")
            report "ERROR: led = 00000000 (no LED on)"
            severity error;

        if count = 1 then
            report "LED @ " & time'image(now) &
                   " : led=" & bits &
                   " (LED" & integer'image(pos) & ")"
                severity note;
        elsif count = 0 then
            report "LED @ " & time'image(now) &
                   " : led=" & bits &
                   " (no LED on)"
                severity note;
        else
            report "LED @ " & time'image(now) &
                   " : led=" & bits &
                   " (score display, R=" &
                   integer'image(to_integer(unsigned(led(7 downto 4)))) &
                   " L=" &
                   integer'image(to_integer(unsigned(led(3 downto 0)))) &
                   ")"
                severity note;
        end if;
    end process;

end Behavioral;