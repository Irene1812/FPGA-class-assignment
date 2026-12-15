------------------------------------------------------------                         --
-- Clock         : 100 MHz (Y9)                           --
-- Reset         : SW7, active high ('1' = reset,         --
--                                  '0' = run)            --
-- VGA output    : hsync / vsync / red / green / blue     --
------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_vga_star is
    Port (
        clk   : in  STD_LOGIC;
        rst   : in  STD_LOGIC;  -- Active high, SW7

        hsync : out STD_LOGIC;
        vsync : out STD_LOGIC;

        red   : out STD_LOGIC_VECTOR(3 downto 0);
        green : out STD_LOGIC_VECTOR(3 downto 0);
        blue  : out STD_LOGIC_VECTOR(3 downto 0)
    );
end top_vga_star;

architecture Behavioral of top_vga_star is

    component vga_star
        Port (
            clk   : in  STD_LOGIC;
            rst   : in  STD_LOGIC;

            hsync : out STD_LOGIC;
            vsync : out STD_LOGIC;

            red   : out STD_LOGIC_VECTOR(3 downto 0);
            green : out STD_LOGIC_VECTOR(3 downto 0);
            blue  : out STD_LOGIC_VECTOR(3 downto 0)
        );
    end component;

begin

    U_VGA_STAR : vga_star
        port map (
            clk   => clk,
            rst   => rst,
            hsync => hsync,
            vsync => vsync,
            red   => red,
            green => green,
            blue  => blue
        );

end Behavioral;
