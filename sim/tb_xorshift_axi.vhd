library ieee;
use ieee.std_logic_1164.all;

entity tb_xorshift_axi is end entity;

architecture sim of tb_xorshift_axi is
    signal finished : boolean := false;
    signal aclk : std_logic := '0';
    signal aresetn : std_logic := '0';
    signal s_axi_awaddr : std_logic_vector(11 downto 0) := (others => '0');
    signal s_axi_awprot : std_logic_vector(2 downto 0) := (others => '0');
    signal s_axi_awvalid : std_logic := '0';
    signal s_axi_awready : std_logic;
    signal s_axi_wdata : std_logic_vector(31 downto 0) := (others => '0');
    signal s_axi_wstrb : std_logic_vector(3 downto 0) := (others => '0');
    signal s_axi_wvalid : std_logic := '0';
    signal s_axi_wready : std_logic;
    signal s_axi_bresp : std_logic_vector(1 downto 0);
    signal s_axi_bvalid : std_logic;
    signal s_axi_bready : std_logic := '0';
    signal s_axi_araddr : std_logic_vector(11 downto 0) := (others => '0');
    signal s_axi_arprot : std_logic_vector(2 downto 0) := (others => '0');
    signal s_axi_arvalid : std_logic := '0';
    signal s_axi_arready : std_logic;
    signal s_axi_rdata : std_logic_vector(31 downto 0);
    signal s_axi_rresp : std_logic_vector(1 downto 0);
    signal s_axi_rvalid : std_logic;
    signal s_axi_rready : std_logic := '0';
    type words is array(natural range <>) of std_logic_vector(31 downto 0);
    constant expected : words := (x"DCA345EA", x"1B5116E6", x"951049AA",
        x"D88D00B0", x"1EC7825E", x"8DB24146", x"9AF81443", x"2AC00F2C");
begin
    aclk <= not aclk after 5 ns when not finished else '0';
    dut : entity work.xorshift_axi
        port map(
            aclk => aclk,
            aresetn => aresetn,
            s_axi_awaddr => s_axi_awaddr,
            s_axi_awprot => s_axi_awprot,
            s_axi_awvalid => s_axi_awvalid,
            s_axi_awready => s_axi_awready,
            s_axi_wdata => s_axi_wdata,
            s_axi_wstrb => s_axi_wstrb,
            s_axi_wvalid => s_axi_wvalid,
            s_axi_wready => s_axi_wready,
            s_axi_bresp => s_axi_bresp,
            s_axi_bvalid => s_axi_bvalid,
            s_axi_bready => s_axi_bready,
            s_axi_araddr => s_axi_araddr,
            s_axi_arprot => s_axi_arprot,
            s_axi_arvalid => s_axi_arvalid,
            s_axi_arready => s_axi_arready,
            s_axi_rdata => s_axi_rdata,
            s_axi_rresp => s_axi_rresp,
            s_axi_rvalid => s_axi_rvalid,
            s_axi_rready => s_axi_rready
        );

    process
        procedure tick is
        begin
            wait until rising_edge(aclk);
            wait for 1 ns;
        end procedure;
        procedure write_addr(addr : std_logic_vector(11 downto 0)) is
        begin
            s_axi_awaddr <= addr;
            s_axi_awvalid <= '1';
            loop
                wait until rising_edge(aclk);
                exit when s_axi_awready = '1';
            end loop;
            s_axi_awvalid <= '0';
        end procedure;
        procedure write_data(value : std_logic_vector(31 downto 0);
                             strobe : std_logic_vector(3 downto 0)) is
        begin
            s_axi_wdata <= value;
            s_axi_wstrb <= strobe;
            s_axi_wvalid <= '1';
            loop
                wait until rising_edge(aclk);
                exit when s_axi_wready = '1';
            end loop;
            s_axi_wvalid <= '0';
        end procedure;
        procedure wr(addr : std_logic_vector(11 downto 0);
                     value : std_logic_vector(31 downto 0);
                     data_first : boolean := false;
                     strobe : std_logic_vector(3 downto 0) := "1111";
                     response : std_logic_vector(1 downto 0) := "00") is
        begin
            if data_first then
                write_data(value, strobe);
                tick;
                write_addr(addr);
            else
                write_addr(addr);
                tick;
                write_data(value, strobe);
            end if;
            while s_axi_bvalid /= '1' loop tick; end loop;
            for i in 1 to 3 loop
                tick;
                assert s_axi_bvalid = '1' and s_axi_bresp = response
                    report "Write response lost or incorrect" severity failure;
            end loop;
            s_axi_bready <= '1';
            tick;
            s_axi_bready <= '0';
        end procedure;
        procedure rd(addr : std_logic_vector(11 downto 0);
                     value : std_logic_vector(31 downto 0);
                     response : std_logic_vector(1 downto 0) := "00") is
        begin
            s_axi_araddr <= addr;
            s_axi_arvalid <= '1';
            loop
                wait until rising_edge(aclk);
                exit when s_axi_arready = '1';
            end loop;
            s_axi_arvalid <= '0';
            for i in 1 to 3 loop
                tick;
                assert s_axi_rvalid = '1' and s_axi_rresp = response and s_axi_rdata = value
                    report "Read data or response lost or incorrect" severity failure;
            end loop;
            s_axi_rready <= '1';
            tick;
            s_axi_rready <= '0';
        end procedure;
    begin
        tick;
        aresetn <= '1';
        rd(x"008", x"05491333");
        for repeat_index in 1 to 2 loop
            wr(x"000", x"00000002", true);
            rd(x"008", x"05491333");
            for i in expected'range loop
                wr(x"000", x"00000004", i mod 2 = 0);
                rd(x"008", expected(i));
                rd(x"004", x"00000000");
            end loop;
        end loop;
        wr(x"000", x"00000002", false, "1110");
        rd(x"008", expected(7));
        wr(x"008", x"ABCDEF01", false, "1111", "10");
        rd(x"00C", x"00000000", "10");
        wr(x"000", x"00000001");
        rd(x"000", x"00000001");
        rd(x"004", x"00000001");
        wr(x"000", x"00000000");
        rd(x"000", x"00000000");
        rd(x"004", x"00000000");
        report "PASS: AXI4-Lite handshakes, backpressure, run, hold, reset and 16 stepped words"
            severity note;
        finished <= true;
        wait;
    end process;

    process
    begin
        wait for 20 us;
        if not finished then
            assert false report "AXI test timeout" severity failure;
        end if;
        wait;
    end process;
end architecture;
