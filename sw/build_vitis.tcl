if {[llength $argv] != 1} {error "Usage: xsct build_vitis.tcl C:/workspace/vitis_xorshift"}
set root [file dirname [file normalize [info script]]]
set ws [file normalize [lindex $argv 0]]
if {[string first " " $ws] >= 0} {error "Vitis 2019.2 requires a workspace without spaces"}
file mkdir $ws
setws $ws
platform create -name xorshift_platform -hw [file join $root mb_xorshift.xsa] -no-boot-bsp
platform active xorshift_platform
domain create -name mb_standalone -proc microblaze_0 -os standalone
domain active mb_standalone
bsp config stdin axi_uartlite_0
bsp config stdout axi_uartlite_0
bsp regenerate
platform generate
app create -name xorshift_uart -platform xorshift_platform -domain mb_standalone -template {Empty Application}
importsources -name xorshift_uart -path [file join $root main.c]
app build -name xorshift_uart
