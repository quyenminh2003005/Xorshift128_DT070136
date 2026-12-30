library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_xorshift_ip is end entity;

architecture sim of tb_xorshift_ip is
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal en : std_logic := '0';
    signal random_out : std_logic_vector(31 downto 0);
    signal valid : std_logic;
    signal finished : boolean := false;
    type words is array(natural range <>) of std_logic_vector(31 downto 0);
    constant expected : words := (x"DCA345EA", x"1B5116E6", x"951049AA",
        x"D88D00B0", x"1EC7825E", x"8DB24146", x"9AF81443", x"2AC00F2C");
begin
    clk <= not clk after 5 ns when not finished else '0';
    dut : entity work.xorshift_ip port map(clk, rst, en, random_out, valid);
    process
        procedure tick is
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;
        procedure check_word(v : std_logic_vector(31 downto 0)) is
        begin
            tick;
            assert random_out = v and valid = '1'
                report "Generated word or valid mismatch" severity failure;
        end procedure;
    begin
        tick;
        assert valid = '0' and random_out = x"05491333"
            report "Reset mismatch" severity failure;
        wait until falling_edge(clk);
        rst <= '0';
        en <= '1';
        for i in expected'range loop
            check_word(expected(i));
        end loop;
        wait until falling_edge(clk);
        en <= '0';
        tick;
        assert random_out = expected(7) and valid = '0'
            report "Hold mismatch" severity failure;
        wait until falling_edge(clk);
        rst <= '1';
        tick;
        assert valid = '0' and random_out = x"05491333"
            report "Second reset mismatch" severity failure;
        wait until falling_edge(clk);
        rst <= '0';
        en <= '1';
        for i in expected'range loop
            check_word(expected(i));
        end loop;
        report "PASS: 16 generated words, reset/reseed and enable hold" severity note;
        finished <= true;
        wait;
    end process;
end architecture;
