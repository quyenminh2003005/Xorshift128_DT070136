library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity xorshift_ip is
    generic (
        SEED_X : std_logic_vector(31 downto 0) := x"075BCD15";
        SEED_Y : std_logic_vector(31 downto 0) := x"159A55E5";
        SEED_Z : std_logic_vector(31 downto 0) := x"1F123BB5";
        SEED_W : std_logic_vector(31 downto 0) := x"05491333"
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        en : in std_logic;
        random_out : out std_logic_vector(31 downto 0);
        valid : out std_logic
    );
end entity;

architecture rtl of xorshift_ip is
    signal x, y, z, w : unsigned(31 downto 0);
    signal valid_reg : std_logic;
begin
    assert (SEED_X or SEED_Y or SEED_Z or SEED_W) /= x"00000000"
        report "Xorshift128 requires a nonzero 128-bit seed" severity failure;
    random_out <= std_logic_vector(w);
    valid <= valid_reg;
    process(clk)
        variable t : unsigned(31 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                x <= unsigned(SEED_X);
                y <= unsigned(SEED_Y);
                z <= unsigned(SEED_Z);
                w <= unsigned(SEED_W);
                valid_reg <= '0';
            elsif en = '1' then
                t := x xor shift_left(x, 11);
                x <= y;
                y <= z;
                z <= w;
                w <= w xor shift_right(w, 19) xor t xor shift_right(t, 8);
                valid_reg <= '1';
            else
                valid_reg <= '0';
            end if;
        end if;
    end process;
end architecture;
