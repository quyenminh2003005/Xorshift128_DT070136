library ieee;
use ieee.std_logic_1164.all;

entity xorshift_axi is
    port (
        aclk : in std_logic;
        aresetn : in std_logic;
        s_axi_awaddr : in std_logic_vector(11 downto 0);
        s_axi_awprot : in std_logic_vector(2 downto 0);
        s_axi_awvalid : in std_logic;
        s_axi_awready : out std_logic;
        s_axi_wdata : in std_logic_vector(31 downto 0);
        s_axi_wstrb : in std_logic_vector(3 downto 0);
        s_axi_wvalid : in std_logic;
        s_axi_wready : out std_logic;
        s_axi_bresp : out std_logic_vector(1 downto 0);
        s_axi_bvalid : out std_logic;
        s_axi_bready : in std_logic;
        s_axi_araddr : in std_logic_vector(11 downto 0);
        s_axi_arprot : in std_logic_vector(2 downto 0);
        s_axi_arvalid : in std_logic;
        s_axi_arready : out std_logic;
        s_axi_rdata : out std_logic_vector(31 downto 0);
        s_axi_rresp : out std_logic_vector(1 downto 0);
        s_axi_rvalid : out std_logic;
        s_axi_rready : in std_logic
    );
    attribute X_INTERFACE_INFO : string;
    attribute X_INTERFACE_PARAMETER : string;
    attribute X_INTERFACE_INFO of aclk : signal is "xilinx.com:signal:clock:1.0 ACLK CLK";
    attribute X_INTERFACE_PARAMETER of aclk : signal is "XIL_INTERFACENAME ACLK, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET aresetn";
    attribute X_INTERFACE_INFO of aresetn : signal is "xilinx.com:signal:reset:1.0 ARESETN RST";
    attribute X_INTERFACE_PARAMETER of aresetn : signal is "XIL_INTERFACENAME ARESETN, POLARITY ACTIVE_LOW";
    attribute X_INTERFACE_INFO of s_axi_awaddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWADDR";
    attribute X_INTERFACE_INFO of s_axi_awprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWPROT";
    attribute X_INTERFACE_INFO of s_axi_awvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWVALID";
    attribute X_INTERFACE_INFO of s_axi_awready : signal is "xilinx.com:interface:aximm:1.0 S_AXI AWREADY";
    attribute X_INTERFACE_INFO of s_axi_wdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI WDATA";
    attribute X_INTERFACE_INFO of s_axi_wstrb : signal is "xilinx.com:interface:aximm:1.0 S_AXI WSTRB";
    attribute X_INTERFACE_INFO of s_axi_wvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI WVALID";
    attribute X_INTERFACE_INFO of s_axi_wready : signal is "xilinx.com:interface:aximm:1.0 S_AXI WREADY";
    attribute X_INTERFACE_INFO of s_axi_bresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI BRESP";
    attribute X_INTERFACE_INFO of s_axi_bvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI BVALID";
    attribute X_INTERFACE_INFO of s_axi_bready : signal is "xilinx.com:interface:aximm:1.0 S_AXI BREADY";
    attribute X_INTERFACE_INFO of s_axi_araddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARADDR";
    attribute X_INTERFACE_INFO of s_axi_arprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARPROT";
    attribute X_INTERFACE_INFO of s_axi_arvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARVALID";
    attribute X_INTERFACE_INFO of s_axi_arready : signal is "xilinx.com:interface:aximm:1.0 S_AXI ARREADY";
    attribute X_INTERFACE_INFO of s_axi_rdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI RDATA";
    attribute X_INTERFACE_INFO of s_axi_rresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI RRESP";
    attribute X_INTERFACE_INFO of s_axi_rvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI RVALID";
    attribute X_INTERFACE_INFO of s_axi_rready : signal is "xilinx.com:interface:aximm:1.0 S_AXI RREADY";
    attribute X_INTERFACE_PARAMETER of s_axi_awaddr : signal is "XIL_INTERFACENAME S_AXI, PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12";
end entity xorshift_axi;

architecture rtl of xorshift_axi is
    signal aw_pending, w_pending, bvalid, rvalid, write_commit : std_logic;
    signal awready, wready : std_logic;
    signal write_addr : std_logic_vector(11 downto 0);
    signal write_strb : std_logic_vector(3 downto 0);
    signal write_data, read_data, random_word : std_logic_vector(31 downto 0);
    signal bresp, rresp : std_logic_vector(1 downto 0);
    signal run, restart, step, sample_valid, core_reset, core_en : std_logic;
begin
    awready <= aresetn and not aw_pending and not bvalid and not write_commit;
    wready <= aresetn and not w_pending and not bvalid and not write_commit;
    s_axi_awready <= awready;
    s_axi_wready <= wready;
    s_axi_bvalid <= bvalid;
    s_axi_bresp <= bresp;
    s_axi_arready <= aresetn and not rvalid;
    s_axi_rvalid <= rvalid;
    s_axi_rdata <= read_data;
    s_axi_rresp <= rresp;

    core_reset <= not aresetn or restart;
    core_en <= run or step;
    core : entity work.xorshift_ip
        port map(aclk, core_reset, core_en, random_word, sample_valid);

    process(aclk)
    begin
        if rising_edge(aclk) then
            if aresetn = '0' then
                aw_pending <= '0';
                w_pending <= '0';
                bvalid <= '0';
                bresp <= "00";
                write_commit <= '0';
                rvalid <= '0';
                rresp <= "00";
                read_data <= (others => '0');
                run <= '0';
                restart <= '0';
                step <= '0';
            else
                restart <= '0';
                step <= '0';
                if awready = '1' and s_axi_awvalid = '1' then
                    write_addr <= s_axi_awaddr;
                    aw_pending <= '1';
                end if;
                if wready = '1' and s_axi_wvalid = '1' then
                    write_data <= s_axi_wdata;
                    write_strb <= s_axi_wstrb;
                    w_pending <= '1';
                end if;
                if bvalid = '1' and s_axi_bready = '1' then
                    bvalid <= '0';
                elsif write_commit = '1' then
                    write_commit <= '0';
                    bvalid <= '1';
                elsif aw_pending = '1' and w_pending = '1' then
                    aw_pending <= '0';
                    w_pending <= '0';
                    write_commit <= '1';
                    bresp <= "00";
                    if write_addr /= x"000" then
                        bresp <= "10";
                    elsif write_strb(0) = '1' then
                        run <= write_data(0);
                        restart <= write_data(1);
                        step <= write_data(2);
                    end if;
                end if;
                if rvalid = '1' then
                    if s_axi_rready = '1' then
                        rvalid <= '0';
                    end if;
                elsif s_axi_arvalid = '1' then
                    rvalid <= '1';
                    rresp <= "00";
                    read_data <= (others => '0');
                    case s_axi_araddr is
                        when x"000" => read_data(0) <= run;
                        when x"004" => read_data(0) <= sample_valid;
                        when x"008" => read_data <= random_word;
                        when others => rresp <= "10";
                    end case;
                end if;
            end if;
        end if;
    end process;
end architecture rtl;

