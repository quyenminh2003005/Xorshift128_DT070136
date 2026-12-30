set root [file dirname [file dirname [file normalize [info script]]]]
if {[llength $argv] == 0} { error "Supply an output directory" }
set build [file normalize [lindex $argv 0]]
create_project mb_xorshift $build -part xc7a35ticsg324-1L
set_property target_language VHDL [current_project]
set repo [file join $build ip_repo]
source [file join $root vivado package_xorshift.tcl]
package_xorshift $root $repo
set_property ip_repo_paths [list $repo] [current_project]
update_ip_catalog
create_bd_design design_1
set clock [create_bd_port -dir I -type clk -freq_hz 100000000 clk]
set reset [create_bd_port -dir I -type rst reset]
set_property CONFIG.POLARITY ACTIVE_HIGH $reset
set rx [create_bd_port -dir I uart_rx]
set tx [create_bd_port -dir O uart_tx]
set mb [create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0]
apply_bd_automation -rule xilinx.com:bd_rule:microblaze -config {local_mem "32KB" ecc "None" cache "None" axi_intc "0" debug_module "Debug Only" axi_periph "Enabled" clk "/clk (100 MHz)"} $mb
set prng [create_bd_cell -type ip -vlnv lab9:embedded:xorshift_axi:1.0 xorshift_axi_0]
set uart [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0]
set_property -dict {CONFIG.C_BAUDRATE 115200} $uart
foreach slave [list $prng/S_AXI $uart/S_AXI] {
    apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Master "/microblaze_0 (Periph)" Clk "Auto"} [get_bd_intf_pins $slave]
}
set reset_cell [lindex [get_bd_cells -filter {VLNV =~ "xilinx.com:ip:proc_sys_reset:*"}] 0]
set reset_pin [get_bd_pins $reset_cell/ext_reset_in]
if {[llength [get_bd_nets -of_objects $reset_pin]] == 0} {
    connect_bd_net $reset $reset_pin
} else {
    set old_reset [get_bd_ports -of_objects [get_bd_nets -of_objects $reset_pin] -quiet]
    if {[llength $old_reset] == 1 && $old_reset ne $reset} {
        disconnect_bd_net [get_bd_nets -of_objects $reset_pin] $old_reset
        delete_bd_objs $old_reset
        connect_bd_net $reset $reset_pin
    }
}

connect_bd_net $rx [get_bd_pins $uart/rx]
connect_bd_net [get_bd_pins $uart/tx] $tx
set rng_seg [get_bd_addr_segs microblaze_0/Data/SEG_xorshift_axi_0_Reg]
set_property offset 0x44A00000 $rng_seg
assign_bd_address
validate_bd_design
save_bd_design
set bd [get_files */design_1.bd]
add_files -norecurse [list [make_wrapper -files $bd -top]]
add_files -fileset constrs_1 [list [file join $root vivado arty_mb.xdc]]
set_property source_mgmt_mode None [current_project]
set_property top design_1_wrapper [current_fileset]
foreach seg [get_bd_addr_segs -of_objects [get_bd_addr_spaces microblaze_0/Data]] {
    puts "ADDRESS $seg [get_property OFFSET $seg] [get_property RANGE $seg]"
}
if {[lindex $argv 1] eq "build"} {
    set_property synth_checkpoint_mode None $bd
    generate_target all $bd
    synth_design -top design_1_wrapper -part xc7a35ticsg324-1L
    opt_design
    place_design
    route_design
    report_timing_summary -file [file join $build mb_timing.rpt]
    report_utilization -file [file join $build mb_utilization.rpt]
    write_bitstream -force [file join $build mb_xorshift.bit]
    write_hw_platform -fixed -force -file [file join $build mb_xorshift.xsa]
}
