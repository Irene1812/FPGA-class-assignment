library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library UNISIM;
use UNISIM.VComponents.ALL;


entity vga_pingpong_game is

    Generic (
        BALL_DIAMETER_PIXELS : positive := 80
    );

    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;

        ball : in STD_LOGIC_VECTOR(7 downto 0);
        direction_right : in STD_LOGIC;

        -- Game state from game_control:
        -- "000" WAIT_START, "001" RIGHT_MOVE,
        -- "010" LEFT_MOVE,  "011" SCORE_SHOW,
        -- "100" GAME_OVER, "101" WAIT_SERVE
        game_state : in STD_LOGIC_VECTOR(2 downto 0);

        left_score  : in integer range 0 to 9;
        right_score : in integer range 0 to 9;

        hsync : out STD_LOGIC;
        vsync : out STD_LOGIC;

        red   : out STD_LOGIC_VECTOR(3 downto 0);
        green : out STD_LOGIC_VECTOR(3 downto 0);
        blue  : out STD_LOGIC_VECTOR(3 downto 0)
    );

end vga_pingpong_game;


architecture Behavioral of vga_pingpong_game is


    --------------------------------------------------
    -- VGA Resolution
    --------------------------------------------------

    constant H_DISPLAY : integer := 1280;
    constant H_FRONT   : integer := 110;
    constant H_SYNC    : integer := 40;
    constant H_BACK    : integer := 220;

    constant V_DISPLAY : integer := 720;
    constant V_FRONT   : integer := 5;
    constant V_SYNC    : integer := 5;
    constant V_BACK    : integer := 20;

    constant H_TOTAL : integer := 1650;
    constant V_TOTAL : integer := 750;


    --------------------------------------------------
    -- Clock
    -- 100 MHz -> 74.25 MHz
    --------------------------------------------------

    signal clkfb       : STD_LOGIC;
    signal clkfb_buf   : STD_LOGIC;
    signal pixel_clk_i : STD_LOGIC;

    signal pixel_clk   : STD_LOGIC;
    signal locked      : STD_LOGIC;

    -- The MMCM RST pin itself is active-high, so it
    -- gets the inverted (active-low) board rst.
    signal rst_i       : STD_LOGIC;


    --------------------------------------------------
    -- VGA Counter
    --------------------------------------------------

    signal h_count : integer range 0 to H_TOTAL - 1 := 0;
    signal v_count : integer range 0 to V_TOTAL - 1 := 0;


    --------------------------------------------------
    -- Ball Position
    --------------------------------------------------

    signal ball_sync1 : STD_LOGIC_VECTOR(7 downto 0) := "00000001";
    signal ball_sync2 : STD_LOGIC_VECTOR(7 downto 0) := "00000001";

    signal ball_index : integer range 0 to 7 := 0;


	--------------------------------------------------
	-- Ball Animation
	--------------------------------------------------
	
	constant ANIMATION_STEPS : integer := 12;
	
	constant BALL_START_X : integer := 100;
	constant BALL_SPACING : integer := 154;
	
	constant BALL_LAST_X : integer :=
	    BALL_START_X + 7 * BALL_SPACING;
	
	
	signal target_ball_x :
	    integer range BALL_START_X to BALL_LAST_X := BALL_START_X;
	
	signal anim_from_x :
	    integer range BALL_START_X to BALL_LAST_X := BALL_START_X;
	
	signal anim_to_x :
	    integer range BALL_START_X to BALL_LAST_X := BALL_START_X;
	
	signal anim_step :
	    integer range 0 to ANIMATION_STEPS := ANIMATION_STEPS;
	
	signal anim_x :
	    integer range BALL_START_X to BALL_LAST_X := BALL_START_X;
	
	
	--------------------------------------------------
	-- Ball Position
	--------------------------------------------------
	
	signal ball_x :
	    integer range BALL_START_X to BALL_LAST_X := BALL_START_X;
	
	-- Ball Center Y
	constant BALL_Y : integer := 350;
	
	-- Ball Radius
	constant BALL_R : integer :=
	    BALL_DIAMETER_PIXELS / 2;


    --------------------------------------------------
    -- Direction Synchronizer
    --------------------------------------------------

    signal dir_sync1 : STD_LOGIC := '1';
    signal dir_sync2 : STD_LOGIC := '1';


    --------------------------------------------------
    -- Game State Synchronizer
    --------------------------------------------------

    signal state_sync1 : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal state_sync2 : STD_LOGIC_VECTOR(2 downto 0) := "000";


    --------------------------------------------------
    -- Score Synchronizer
    --------------------------------------------------

    signal left_score_sync1  : integer range 0 to 9 := 0;
    signal left_score_sync2  : integer range 0 to 9 := 0;

    signal right_score_sync1 : integer range 0 to 9 := 0;
    signal right_score_sync2 : integer range 0 to 9 := 0;


    --------------------------------------------------
    -- Pixel Output
    --------------------------------------------------

    signal red_i   : STD_LOGIC_VECTOR(3 downto 0);
    signal green_i : STD_LOGIC_VECTOR(3 downto 0);
    signal blue_i  : STD_LOGIC_VECTOR(3 downto 0);


    --------------------------------------------------
    -- Function
    -- Decode 8-bit one-hot ball
    --------------------------------------------------

    function decode_ball(
        b : STD_LOGIC_VECTOR(7 downto 0)
    ) return integer is

    begin

        case b is

            when "00000001" => return 0;
            when "00000010" => return 1;
            when "00000100" => return 2;
            when "00001000" => return 3;
            when "00010000" => return 4;
            when "00100000" => return 5;
            when "01000000" => return 6;
            when "10000000" => return 7;

            when others => return 0;

        end case;

    end function;


    --------------------------------------------------
    -- 5x7 Font
    --------------------------------------------------

    function glyph_row(
        c : character;
        r : integer
    ) return STD_LOGIC_VECTOR is

    begin

        case c is

            when 'A' =>
                case r is
                    when 0 => return "01110";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "11111";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "10001";
                    when others => return "00000";
                end case;

            when 'C' =>
                case r is
                    when 0 => return "01110";
                    when 1 => return "10001";
                    when 2 => return "10000";
                    when 3 => return "10000";
                    when 4 => return "10000";
                    when 5 => return "10001";
                    when 6 => return "01110";
                    when others => return "00000";
                end case;

            when 'D' =>
                case r is
                    when 0 => return "11110";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "10001";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "11110";
                    when others => return "00000";
                end case;

            when 'E' =>
                case r is
                    when 0 => return "11111";
                    when 1 => return "10000";
                    when 2 => return "10000";
                    when 3 => return "11110";
                    when 4 => return "10000";
                    when 5 => return "10000";
                    when 6 => return "11111";
                    when others => return "00000";
                end case;

            when 'F' =>
                case r is
                    when 0 => return "11111";
                    when 1 => return "10000";
                    when 2 => return "10000";
                    when 3 => return "11110";
                    when 4 => return "10000";
                    when 5 => return "10000";
                    when 6 => return "10000";
                    when others => return "00000";
                end case;

            when 'G' =>
                case r is
                    when 0 => return "01111";
                    when 1 => return "10000";
                    when 2 => return "10000";
                    when 3 => return "10111";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "01111";
                    when others => return "00000";
                end case;

            when 'H' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "11111";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "10001";
                    when others => return "00000";
                end case;

            when 'I' =>
                case r is
                    when 0 => return "11111";
                    when 1 => return "00100";
                    when 2 => return "00100";
                    when 3 => return "00100";
                    when 4 => return "00100";
                    when 5 => return "00100";
                    when 6 => return "11111";
                    when others => return "00000";
                end case;

            when 'L' =>
                case r is
                    when 0 => return "10000";
                    when 1 => return "10000";
                    when 2 => return "10000";
                    when 3 => return "10000";
                    when 4 => return "10000";
                    when 5 => return "10000";
                    when 6 => return "11111";
                    when others => return "00000";
                end case;

            when 'M' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "11011";
                    when 2 => return "10101";
                    when 3 => return "10101";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "10001";
                    when others => return "00000";
                end case;

            when 'N' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "11001";
                    when 2 => return "10101";
                    when 3 => return "10011";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "10001";
                    when others => return "00000";
                end case;

            when 'O' =>
                case r is
                    when 0 => return "01110";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "10001";
                    when 4 => return "10001";
                    when 5 => return "10001";
                    when 6 => return "01110";
                    when others => return "00000";
                end case;

            when 'P' =>
                case r is
                    when 0 => return "11110";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "11110";
                    when 4 => return "10000";
                    when 5 => return "10000";
                    when 6 => return "10000";
                    when others => return "00000";
                end case;

            when 'R' =>
                case r is
                    when 0 => return "11110";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "11110";
                    when 4 => return "10100";
                    when 5 => return "10010";
                    when 6 => return "10001";
                    when others => return "00000";
                end case;

            when 'S' =>
                case r is
                    when 0 => return "01111";
                    when 1 => return "10000";
                    when 2 => return "10000";
                    when 3 => return "01110";
                    when 4 => return "00001";
                    when 5 => return "00001";
                    when 6 => return "11110";
                    when others => return "00000";
                end case;

            when 'T' =>
                case r is
                    when 0 => return "11111";
                    when 1 => return "00100";
                    when 2 => return "00100";
                    when 3 => return "00100";
                    when 4 => return "00100";
                    when 5 => return "00100";
                    when 6 => return "00100";
                    when others => return "00000";
                end case;

            when 'V' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "10001";
                    when 4 => return "10001";
                    when 5 => return "01010";
                    when 6 => return "00100";
                    when others => return "00000";
                end case;

            when 'W' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "10001";
                    when 2 => return "10001";
                    when 3 => return "10101";
                    when 4 => return "10101";
                    when 5 => return "10101";
                    when 6 => return "01010";
                    when others => return "00000";
                end case;

            when 'Y' =>
                case r is
                    when 0 => return "10001";
                    when 1 => return "10001";
                    when 2 => return "01010";
                    when 3 => return "00100";
                    when 4 => return "00100";
                    when 5 => return "00100";
                    when 6 => return "00100";
                    when others => return "00000";
                end case;

            when '_' =>
                case r is
                    when 0 => return "00000";
                    when 1 => return "00000";
                    when 2 => return "00000";
                    when 3 => return "00000";
                    when 4 => return "00000";
                    when 5 => return "00000";
                    when 6 => return "11111";
                    when others => return "00000";
                end case;

            when others =>

                return "00000";

        end case;

    end function;


    --------------------------------------------------
    -- Text Pixel Function
    --------------------------------------------------

    function text_pixel(
        s : string;
        px : integer;
        py : integer;
        x0 : integer;
        y0 : integer;
        scale : integer
    ) return boolean is

        variable col : integer;
        variable row : integer;

        variable bits : STD_LOGIC_VECTOR(4 downto 0);

    begin

        if px < x0 or py < y0 then
            return false;
        end if;

        col := (px - x0) / scale;
        row := (py - y0) / scale;

        if row < 0 or row > 6 then
            return false;
        end if;

        for i in s'range loop

            if col = (i - s'low) * 6 + 0 or
               col = (i - s'low) * 6 + 1 or
               col = (i - s'low) * 6 + 2 or
               col = (i - s'low) * 6 + 3 or
               col = (i - s'low) * 6 + 4 then

                bits := glyph_row(s(i), row);

                if bits(4 - (col - (i - s'low) * 6)) = '1' then
                    return true;
                end if;

            end if;

        end loop;

        return false;

    end function;


    --------------------------------------------------
    -- Seven Segment Score
    --------------------------------------------------

    function score_pixel(
        digit : integer;
        px : integer;
        py : integer;
        x0 : integer;
        y0 : integer
    ) return boolean is

        variable x : integer;
        variable y : integer;

        variable seg : STD_LOGIC_VECTOR(6 downto 0);

        variable active : boolean;

    begin

        x := px - x0;
        y := py - y0;

        case digit is

            when 0 => seg := "1111110";
            when 1 => seg := "0110000";
            when 2 => seg := "1101101";
            when 3 => seg := "1111001";
            when 4 => seg := "0110011";
            when 5 => seg := "1011011";
            when 6 => seg := "1011111";
            when 7 => seg := "1110000";
            when 8 => seg := "1111111";
            when 9 => seg := "1111011";

            when others => seg := "0000000";

        end case;

        active := false;

        -- Segment A

        if seg(6) = '1' and
           x >= 10 and x <= 38 and
           y >= 0 and y <= 7 then
            active := true;
        end if;

        -- Segment B

        if seg(5) = '1' and
           x >= 41 and x <= 48 and
           y >= 8 and y <= 35 then
            active := true;
        end if;

        -- Segment C

        if seg(4) = '1' and
           x >= 41 and x <= 48 and
           y >= 44 and y <= 71 then
            active := true;
        end if;

        -- Segment D

        if seg(3) = '1' and
           x >= 10 and x <= 38 and
           y >= 73 and y <= 80 then
            active := true;
        end if;

        -- Segment E

        if seg(2) = '1' and
           x >= 0 and x <= 7 and
           y >= 44 and y <= 71 then
            active := true;
        end if;

        -- Segment F

        if seg(1) = '1' and
           x >= 0 and x <= 7 and
           y >= 8 and y <= 35 then
            active := true;
        end if;

        -- Segment G

        if seg(0) = '1' and
           x >= 10 and x <= 38 and
           y >= 36 and y <= 43 then
            active := true;
        end if;

        return active;

    end function;


    --------------------------------------------------
    -- MMCM
    -- 100 MHz -> 74.25 MHz
    --------------------------------------------------

begin

    -- Board rst is active-low ('1' = run); the MMCM
    -- RST pin is active-high, so invert it here only.
    rst_i <= not rst;

    MMCM_CLOCK : MMCME2_BASE

        generic map (

            BANDWIDTH => "OPTIMIZED",

            CLKIN1_PERIOD => 10.000,

            DIVCLK_DIVIDE => 4,

            CLKFBOUT_MULT_F => 37.125,

            CLKOUT0_DIVIDE_F => 12.5,

            CLKOUT0_PHASE => 0.0,

            CLKFBOUT_PHASE => 0.0,

            STARTUP_WAIT => FALSE

        )

        port map (

            CLKIN1 => clk,

            CLKFBIN => clkfb_buf,

            RST => rst_i,

            PWRDWN => '0',

            CLKFBOUT => clkfb,

            CLKOUT0 => pixel_clk_i,

            LOCKED => locked,

            CLKOUT1 => open,
            CLKOUT2 => open,
            CLKOUT3 => open,
            CLKOUT4 => open,
            CLKOUT5 => open,
            CLKOUT6 => open,

            CLKFBOUTB => open,

            CLKOUT0B => open,
            CLKOUT1B => open,
            CLKOUT2B => open,
            CLKOUT3B => open

        );


    --------------------------------------------------
    -- Clock Buffer
    --------------------------------------------------

    BUFG_FB : BUFG
        port map (
            I => clkfb,
            O => clkfb_buf
        );


    BUFG_PIXEL : BUFG
        port map (
            I => pixel_clk_i,
            O => pixel_clk
        );


    --------------------------------------------------
    -- Synchronize Game Data
    --------------------------------------------------

    Sync_Data : process(pixel_clk)
    begin

        if rising_edge(pixel_clk) then

            if rst = '0' or locked = '0' then

                ball_sync1 <= "00000001";
                ball_sync2 <= "00000001";

                dir_sync1 <= '1';
                dir_sync2 <= '1';

                state_sync1 <= "000";   -- WAIT_START
                state_sync2 <= "000";

                left_score_sync1 <= 0;
                left_score_sync2 <= 0;

                right_score_sync1 <= 0;
                right_score_sync2 <= 0;

            else

                ball_sync1 <= ball;
                ball_sync2 <= ball_sync1;

                dir_sync1 <= direction_right;
                dir_sync2 <= dir_sync1;

                state_sync1 <= game_state;
                state_sync2 <= state_sync1;

                left_score_sync1 <= left_score;
                left_score_sync2 <= left_score_sync1;

                right_score_sync1 <= right_score;
                right_score_sync2 <= right_score_sync1;

            end if;

        end if;

    end process Sync_Data;


    --------------------------------------------------
    -- Decode Ball Position
    --------------------------------------------------

    ball_index <= decode_ball(ball_sync2);



	--------------------------------------------------
	-- Smooth Ball Animation
	--------------------------------------------------
	
	Ball_Animation : process(pixel_clk)
	begin
	
	    if rising_edge(pixel_clk) then
	
	        if rst = '0' or locked = '0' then
	
	            anim_from_x <= BALL_START_X;
	            anim_to_x <= BALL_START_X;
	
	            anim_step <= ANIMATION_STEPS;
	
	        elsif h_count = 0 and v_count = 0 then
	
	            --------------------------------------
	            -- New Ball Position
	            --------------------------------------
	
	            if target_ball_x /= anim_to_x then
	
	                -- Start from current animation position
	                anim_from_x <= anim_x;
	
	                -- Set new target position
	                anim_to_x <= target_ball_x;
	
	                -- Restart animation
	                anim_step <= 0;
	
	
	            --------------------------------------
	            -- Continue Animation
	            --------------------------------------
	
	            elsif anim_step < ANIMATION_STEPS then
	
	                anim_step <= anim_step + 1;
	
	            end if;
	
	        end if;
	
	    end if;
	
	end process Ball_Animation;


	--------------------------------------------------
	-- Ball Position Interpolation
	--------------------------------------------------
	
	target_ball_x <=
	    BALL_START_X + ball_index * BALL_SPACING;
	
	
	anim_x <=
	    anim_from_x +
	    ((anim_to_x - anim_from_x) * anim_step)
	    / ANIMATION_STEPS;
	
	
	ball_x <= anim_x;


    --------------------------------------------------
    -- VGA Timing Counter
    --------------------------------------------------

    Timing_Counter : process(pixel_clk)
    begin

        if rising_edge(pixel_clk) then

            if rst = '0' or locked = '0' then

                h_count <= 0;
                v_count <= 0;

            else

                if h_count = H_TOTAL - 1 then

                    h_count <= 0;

                    if v_count = V_TOTAL - 1 then

                        v_count <= 0;

                    else

                        v_count <= v_count + 1;

                    end if;

                else

                    h_count <= h_count + 1;

                end if;

            end if;

        end if;

    end process Timing_Counter;


    --------------------------------------------------
    -- HSYNC / VSYNC
    -- 720p Positive Sync
    --------------------------------------------------

    hsync <= '1' when
        h_count >= H_DISPLAY + H_FRONT and
        h_count < H_DISPLAY + H_FRONT + H_SYNC
        else '0';

    vsync <= '1' when
        v_count >= V_DISPLAY + V_FRONT and
        v_count < V_DISPLAY + V_FRONT + V_SYNC
        else '0';


	--------------------------------------------------
	-- Pixel Drawing
	--------------------------------------------------

	Pixel_Drawing : process(
		h_count,
		v_count,
		ball_x,
		dir_sync2,
		state_sync2,
		left_score_sync2,
		right_score_sync2,
		locked
	)

		variable dx : integer;
		variable dy : integer;

		variable distance2 : integer;

		variable px : integer;
		variable py : integer;

		variable r : STD_LOGIC_VECTOR(3 downto 0);
		variable g : STD_LOGIC_VECTOR(3 downto 0);
		variable b : STD_LOGIC_VECTOR(3 downto 0);

	begin

		-- 目前掃描的像素座標
		px := h_count;
		py := v_count;

		-- 預設輸出為黑色
		r := "0000";
		g := "0000";
		b := "0000";


		if locked = '1' and
		   px < H_DISPLAY and
		   py < V_DISPLAY then


			--------------------------------------------------
			-- 1. Background
			--------------------------------------------------

			-- 深藍色背景
			r := "0000";
			g := "0000";
			b := "1000";


			--------------------------------------------------
			-- 2. Player Text
			--------------------------------------------------

			-- 左側玩家名稱
			if text_pixel(
				"LEFT PLAYER",
				px, py,
				200, 50,
				4
			) then

				r := "1111";
				g := "1111";
				b := "1111";

			end if;


			-- 右側玩家名稱
			if text_pixel(
				"RIGHT PLAYER",
				px, py,
				800, 50,
				4
			) then

				r := "1111";
				g := "1111";
				b := "1111";

			end if;


			--------------------------------------------------
			-- 3. Score
			--------------------------------------------------

			-- 左側分數
			if score_pixel(
				left_score_sync2,
				px, py,
				350, 110
			) then

				r := "1111";
				g := "1111";
				b := "1111";

			end if;


			-- 右側分數
			if score_pixel(
				right_score_sync2,
				px, py,
				950, 110
			) then

				r := "1111";
				g := "1111";
				b := "1111";

			end if;


			--------------------------------------------------
			-- 4. Game State Text
			-- Shows the current FSM state from game_control.
			--------------------------------------------------

			case state_sync2 is

				when "000" =>   -- WAIT_START, yellow

					if text_pixel(
						"WAIT_START",
						px, py,
						522, 235,
						4
					) then

						r := "1111";
						g := "1111";
						b := "0000";

					end if;


				when "001" =>   -- RIGHT_MOVE, green

					if text_pixel(
						"RIGHT_MOVE",
						px, py,
						522, 235,
						4
					) then

						r := "0000";
						g := "1111";
						b := "0000";

					end if;


				when "010" =>   -- LEFT_MOVE, green

					if text_pixel(
						"LEFT_MOVE",
						px, py,
						534, 235,
						4
					) then

						r := "0000";
						g := "1111";
						b := "0000";

					end if;


				when "011" =>   -- SCORE_SHOW, cyan

					if text_pixel(
						"SCORE_SHOW",
						px, py,
						522, 235,
						4
					) then

						r := "0000";
						g := "1111";
						b := "1111";

					end if;


				when "100" =>   -- GAME_OVER, red

					if text_pixel(
						"GAME_OVER",
						px, py,
						534, 235,
						4
					) then

						r := "1111";
						g := "0000";
						b := "0000";

					end if;


				when "101" =>   -- WAIT_SERVE, yellow

					if text_pixel(
						"WAIT_SERVE",
						px, py,
						522, 235,
						4
					) then

						r := "1111";
						g := "1111";
						b := "0000";

					end if;


				when others =>

					null;

			end case;


			--------------------------------------------------
			-- 5. Ball
			--------------------------------------------------

			-- 計算目前像素與球中心的距離
			dx := px - ball_x;
			dy := py - BALL_Y;

			distance2 := dx * dx + dy * dy;


			-- 判斷是否位於球的圓形範圍內
			if distance2 <= BALL_R * BALL_R then

				r := "1111";
				g := "1111";
				b := "1111";

			end if;


			--------------------------------------------------
			-- 6. Direction Text
			-- Only in RIGHT_MOVE / LEFT_MOVE; in the other
			-- states the ball is not moving, so showing
			-- MOVING LEFT/RIGHT would be wrong.
			--------------------------------------------------

			if state_sync2 = "001" or
			   state_sync2 = "010" then

			if dir_sync2 = '1' then

				-- 球向右移動
				if text_pixel(
					"MOVING RIGHT",
					px, py,
					520, 640,
					3
				) then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;


				-- 右方向箭頭
				if py >= 665 and py <= 671 and
				   px >= 800 and px <= 850 then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;

				if px >= 850 and px <= 864 and
				   py >= 657 and py <= 679 and
				   (py - 657) <= (px - 850) + 7 and
				   (py - 657) >= 7 - (px - 850) then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;


			else

				-- 球向左移動
				if text_pixel(
					"MOVING LEFT",
					px, py,
					520, 640,
					3
				) then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;


				-- 左方向箭頭
				if py >= 665 and py <= 671 and
				   px >= 430 and px <= 480 then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;

				if px >= 416 and px <= 430 and
				   py >= 657 and py <= 679 and
				   (py - 657) <= (430 - px) + 7 and
				   (py - 657) >= 7 - (430 - px) then

					r := "1111";
					g := "1111";
					b := "1111";

				end if;

			end if;

			end if;

		end if;


		--------------------------------------------------
		-- RGB Output
		--------------------------------------------------

		red_i <= r;
		green_i <= g;
		blue_i <= b;

	end process;


    --------------------------------------------------
    -- RGB Output
    --------------------------------------------------

    red <= red_i;
    green <= green_i;
    blue <= blue_i;


end Behavioral;