# Package the VHDL slave explicitly to keep the IP portable across projects.
proc package_xorshift {root repo} {
    set ipdir [file join $repo xorshift_axi]
    file mkdir [file join $ipdir rtl]
    set files {rtl/xorshift_ip.vhd rtl/xorshift_axi.vhd}
    foreach f $files { file copy -force [file join $root $f] [file join $ipdir $f] }
    set core [ipx::create_core lab9 embedded xorshift_axi 1.0]
    set_property root_directory $ipdir $core
    set_property xml_file_name [file join $ipdir component.xml] $core
    set_property display_name "Xorshift128 AXI4-Lite" $core
    set_property supported_families {artix7 Production} $core
    foreach kind {synthesis behavioralsimulation} {
        set group [ipx::add_file_group -type "xilinx_vhdl${kind}" xilinx_vhdl${kind} $core]
        set_property model_name xorshift_axi $group
        foreach f $files {
            set ipfile [ipx::add_file $f $group]
            set_property type vhdlSource $ipfile
            set_property library_name xil_defaultlib $ipfile
        }
    }
    foreach {name direction width} {
        aclk in 1
        aresetn in 1
        s_axi_awaddr in 12
        s_axi_awprot in 3
        s_axi_awvalid in 1
        s_axi_awready out 1
        s_axi_wdata in 32
        s_axi_wstrb in 4
        s_axi_wvalid in 1
        s_axi_wready out 1
        s_axi_bresp out 2
        s_axi_bvalid out 1
        s_axi_bready in 1
        s_axi_araddr in 12
        s_axi_arprot in 3
        s_axi_arvalid in 1
        s_axi_arready out 1
        s_axi_rdata out 32
        s_axi_rresp out 2
        s_axi_rvalid out 1
        s_axi_rready in 1
    } {
        set pin [ipx::add_port $name $core]
        set_property direction $direction $pin
        if {$width > 1} {
            set_property size_left [expr {$width - 1}] $pin
            set_property size_right 0 $pin
        }
    }
    set bus [ipx::add_bus_interface S_AXI $core]
    set_property abstraction_type_vlnv xilinx.com:interface:aximm_rtl:1.0 $bus
    set_property bus_type_vlnv xilinx.com:interface:aximm:1.0 $bus
    set_property interface_mode slave $bus
    foreach port [ipx::get_ports s_axi_* -of_objects $core] {
        set name [get_property name $port]
        set map [ipx::add_port_map [string toupper [string range $name 6 end]] $bus]
        set_property physical_name $name $map
    }
    foreach {name value} {PROTOCOL AXI4LITE DATA_WIDTH 32 ADDR_WIDTH 12} {
        set_property value $value [ipx::add_bus_parameter $name $bus]
    }
    set mem [ipx::add_memory_map S_AXI $core]
    set_property slave_memory_map_ref S_AXI $bus
    set block [ipx::add_address_block Reg $mem]
    set_property range 4096 $block
    set_property width 32 $block
    set_property usage register $block
    ipx::infer_bus_interface aclk xilinx.com:signal:clock_rtl:1.0 $core
    ipx::infer_bus_interface aresetn xilinx.com:signal:reset_rtl:1.0 $core
    ipx::associate_bus_interfaces -busif S_AXI -clock aclk $core
    set clk_bus [ipx::get_bus_interfaces aclk -of_objects $core]
    set_property value aresetn [ipx::add_bus_parameter ASSOCIATED_RESET $clk_bus]
    set rst_bus [ipx::get_bus_interfaces aresetn -of_objects $core]
    set_property value ACTIVE_LOW [ipx::add_bus_parameter POLARITY $rst_bus]
    ipx::update_checksums $core
    ipx::save_core $core
}

