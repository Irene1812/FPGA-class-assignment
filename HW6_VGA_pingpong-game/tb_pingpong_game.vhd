library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top_pingpong_ball is
end tb_top_pingpong_ball;

architecture Behavioral of tb_top_pingpong_ball is

    --------------------------------------------------
    -- Inputs (all initialized, so nothing starts 'U')
    --------------------------------------------------
    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '0';   -- active-low
    signal start_btn : STD_LOGIC := '0';
    signal left_hit  : STD_LOGIC := '0';
    signal right_hit : STD_LOGIC := '0';

    --------------------------------------------------
    -- Outputs
    --------------------------------------------------
    signal led   : STD_LOGIC_VECTOR(7 downto 0);
    signal hsync : STD_LOGIC;
    signal vsync : STD_LOGIC;
    signal red   : STD_LOGIC_VECTOR(3 downto 0);
    signal green : STD_LOGIC_VECTOR(3 downto 0);
    signal blue  : STD_LOGIC_VECTOR(3 downto 0);

    constant CLK_PERIOD : time := 10 ns;   -- 100 MHz

    --------------------------------------------------
    -- Press a button for 1 us, then release it for
    -- 1 us. DEBOUNCE_TIME is 10 cycles (100 ns) in
    -- this testbench, so 1 us is long enough for the
    -- synchronizer + debounce to produce one pulse,
    -- and the release lets the debounce re-arm.
    --------------------------------------------------
    procedure press(signal btn : out STD_LOGIC) is
    begin
        btn <= '1';
        wait for 1 us;
        btn <= '0';
        wait for 1 us;
    end procedure;

begin

    --------------------------------------------------
    -- UUT
    --------------------------------------------------
    UUT : entity work.top_pingpong_game
        generic map (
            MOVE_DIVIDER        => 1000,   -- ball step: 10 us
            DEBOUNCE_TIME       => 10,
            SCORE_DISPLAY_TIME  => 2000,   -- score show: 20 us
            BALL_DIAMETER_PIXELS => 80
        )
        port map (
            clk       => clk,
            rst       => rst,
            start_btn => start_btn,
            left_hit  => left_hit,
            right_hit => right_hit,

            led       => led,
            hsync     => hsync,
            vsync     => vsync,
            red       => red,
            green     => green,
            blue      => blue
        );

    clk <= not clk after CLK_PERIOD / 2;

    LED_Monitor : process(led)

        variable ones : integer;
        variable pos  : integer;
        variable bits : string(1 to 8);

    begin

        ones := 0;
        pos  := 0;

        for i in 0 to 7 loop
            case led(7 - i) is
                when '1' =>
                    bits(i + 1) := '1';
                    ones := ones + 1;
                    pos  := 7 - i;
                when '0' =>
                    bits(i + 1) := '0';
                when others =>
                    bits(i + 1) := 'U';
            end case;
        end loop;

        if ones = 1 then
            report "LED @ " & time'image(now) &
                   " : led=" & bits &
                   " (LED" & integer'image(pos) & ")"
                severity note;
        elsif ones > 1 then
            report "LED @ " & time'image(now) &
                   " : led=" & bits &
                   " (score R" &
                   integer'image(to_integer(unsigned(led(7 downto 4)))) &
                   ":L" &
                   integer'image(to_integer(unsigned(led(3 downto 0)))) &
                   ")"
                severity note;
        else
            report "LED @ " & time'image(now) &
                   " : led=" & bits
                severity note;
        end if;

    end process LED_Monitor;

    --------------------------------------------------
    -- Stimulus
    --------------------------------------------------
    process
    begin

        --------------------------------------------------
        -- 1. Reset and START
        -- WAIT_START -> RIGHT_MOVE (left serves, LED0)
        --------------------------------------------------
        rst <= '0';
        wait for 100 ns;

        rst <= '1';

        -- Wait for the VGA MMCM to lock and the pixel
        -- clock to start (hsync period is about
        -- 22.2 us, so this also covers several lines)
        wait for 50 us;

        press(start_btn);

        --------------------------------------------------
        -- 2. Right player hits successfully at LED7
        -- RIGHT_MOVE -> LEFT_MOVE
        --------------------------------------------------
        wait until led = "10000000";   -- ball at LED7
        press(right_hit);

        -- Ball now moves left: next position is LED6
        -- (it may already be there if a move_tick fell
        -- inside the 2 us button press)
        if led /= "01000000" then
            wait until led = "01000000";
        end if;

        --------------------------------------------------
        -- 3. Left player hits successfully at LED0
        -- LEFT_MOVE -> RIGHT_MOVE
        --------------------------------------------------
        wait until led = "00000001";   -- ball at LED0
        press(left_hit);

        -- Ball now moves right: next position is LED1
        if led /= "00000010" then
            wait until led = "00000010";
        end if;

        --------------------------------------------------
        -- 4. Left player fouls during RIGHT_MOVE
        -- Right scores (1:0), right serves next
        -- RIGHT_MOVE -> SCORE_SHOW -> LEFT_MOVE
        --------------------------------------------------
        press(left_hit);

        assert led = "00010000"
            report "ERROR: score should be right 1, left 0"
            severity error;

        -- Score show ends -> WAIT_SERVE: no auto serve,
        -- score stays displayed until START is pressed
        wait for 25 us;
        assert led = "00010000"
            report "ERROR: WAIT_SERVE should keep showing score 1:0"
            severity error;
        press(start_btn);              -- scorer serves
        wait until led = "10000000";   -- right serves from LED7

        --------------------------------------------------
        -- 5. Right player fouls during LEFT_MOVE
        -- Left scores (1:1), left serves next
        -- LEFT_MOVE -> SCORE_SHOW -> RIGHT_MOVE
        --------------------------------------------------
        press(right_hit);

        assert led = "00010001"
            report "ERROR: score should be right 1, left 1"
            severity error;

        -- Score show ends -> WAIT_SERVE, press START
        wait for 25 us;
        assert led = "00010001"
            report "ERROR: WAIT_SERVE should keep showing score 1:1"
            severity error;
        press(start_btn);
        wait until led = "00000001";   -- left serves from LED0

        --------------------------------------------------
        -- 6. Right player presses early, then misses
        -- An early press by the receiving player is
        -- ignored by the current game_control (only
        -- the serving player's press is a foul), so
        -- the ball keeps moving; nobody hits at LED7,
        -- so left scores (1:2) and serves again.
        -- RIGHT_MOVE -> SCORE_SHOW -> RIGHT_MOVE
        --------------------------------------------------
        wait until led = "00001000";   -- ball at LED3
        press(right_hit);              -- too early

        assert led /= "00100001"
            report "ERROR: early right press should not score"
            severity error;

        wait until led = "10000000";   -- ball reaches LED7

        -- No hit: miss on the next move_tick
        wait until led = "00010010";   -- score right 1, left 2

        -- Score show ends -> WAIT_SERVE, press START
        wait for 25 us;
        assert led = "00010010"
            report "ERROR: WAIT_SERVE should keep showing score 1:2"
            severity error;
        press(start_btn);
        wait until led = "00000001";   -- left serves from LED0

        --------------------------------------------------
        -- 7. Right player hits, left keeps missing
        -- Each miss gives right one point and right
        -- serves again, until right reaches 9.
        -- LEFT_MOVE -> SCORE_SHOW -> LEFT_MOVE ...
        -- ... -> SCORE_SHOW -> GAME_OVER
        --------------------------------------------------
        wait until led = "10000000";   -- ball at LED7
        press(right_hit);              -- now LEFT_MOVE

        for right_score in 2 to 9 loop

            -- Ball travels LED7 -> LED0, nobody hits
            wait until led = "00000001";

            -- Miss happens on the next move_tick
            -- (within 10 us); check the score after it
            wait for 12 us;

            assert led(7 downto 4) =
                   std_logic_vector(to_unsigned(right_score, 4))
                report "ERROR: right score should be " &
                       integer'image(right_score)
                severity error;

            assert led(3 downto 0) = "0010"
                report "ERROR: left score should stay 2"
                severity error;

            if right_score < 9 then
                -- Score show ends -> WAIT_SERVE: still
                -- showing the score, no auto serve
                wait for 25 us;
                assert led(7 downto 4) =
                       std_logic_vector(to_unsigned(right_score, 4))
                    report "ERROR: WAIT_SERVE should keep the score"
                    severity error;
                press(start_btn);      -- scorer serves
                wait until led = "10000000";
            end if;

        end loop;

        --------------------------------------------------
        -- 8. GAME_OVER, then restart with START
        -- SCORE_SHOW (9:2) -> GAME_OVER -> RIGHT_MOVE
        -- with both scores reset to 0
        --------------------------------------------------
        wait for 25 us;   -- score show ends -> GAME_OVER

        assert led = "10010010"
            report "ERROR: GAME_OVER should show score 9:2"
            severity error;

        press(start_btn);

        -- New game: ball back at LED0, moving right
        if led /= "00000010" then
            wait until led = "00000010";
        end if;

        report "tb_top_pingpong_ball stimulus finished"
            severity note;

        wait;

    end process;

end Behavioral;
