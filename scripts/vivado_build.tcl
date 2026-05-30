set part xc7z020clg400-1
set proj_name tte_mizar_z7
set proj_dir [file normalize ./build/vivado]
set src_dir  [file normalize ./rtl]
set constr_dir [file normalize ./constraints]

create_project $proj_name $proj_dir -part $part -force

set_property board_part microphase:mizar_z7:1.0 [current_project]
set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]
set_property source_mgmt_mode DisplayOnly [current_project]

add_files [glob $src_dir/**/*.sv]
add_files [glob $src_dir/**/*.v]
add_files [glob $constr_dir/*.xdc]

set_property file_type {VHDL 2008} [get_files *.vhd]

update_compile_order -fileset sources_1

set_property top tte_top [current_fileset]

create_bd_design "tte_system"

startgroup
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps7
endgroup

set_property -dict [list \
    CONFIG.preset {ZC702} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_USE_S_AXI_HP0 {1} \
    CONFIG.PCW_USE_S_AXI_HP1 {0} \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_USE_M_AXI_GP1 {0} \
    CONFIG.PCW_IRQ_F2P_INTR {1} \
    CONFIG.PCW_F2P_INTR_PORT {1} \
    CONFIG.PCW_EN_ENET0 {1} \
    CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_ENET0_ENET0_IO {MIO 16 .. 27} \
] [get_bd_cells ps7]

startgroup
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
endgroup

set_property -dict [list \
    CONFIG.NUM_MI {1} \
    CONFIG.NUM_SI {1} \
] [get_bd_cells axi_interconnect_0]

connect_bd_intf_net [get_bd_intf_pins ps7/M_AXI_GP0] [get_bd_intf_pins axi_interconnect_0/S00_AXI]

startgroup
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
endgroup

connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins axi_gpio_0/S_AXI]

connect_bd_net [get_bd_pins ps7/FCLK_CLK0] [get_bd_pins axi_interconnect_0/ACLK]
connect_bd_net [get_bd_pins ps7/FCLK_CLK0] [get_bd_pins axi_interconnect_0/S00_ACLK]
connect_bd_net [get_bd_pins ps7/FCLK_CLK0] [get_bd_pins axi_interconnect_0/M00_ACLK]
connect_bd_net [get_bd_pins ps7/FCLK_CLK0] [get_bd_pins axi_gpio_0/s_axi_aclk]

connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins axi_interconnect_0/ARESETN]
connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins axi_interconnect_0/S00_ARESETN]
connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins axi_interconnect_0/M00_ARESETN]
connect_bd_net [get_bd_pins ps7/FCLK_RESET0_N] [get_bd_pins axi_gpio_0/s_axi_aresetn]

assign_bd_address

validate_bd_design
save_bd_design

make_wrapper -files [get_files $proj_dir/$proj_name.srcs/sources_1/bd/tte_system/tte_system.bd] -top

add_files -norecurse $proj_dir/$proj_name.gen/sources_1/bd/tte_system/hdl/tte_system_wrapper.v
update_compile_order -fileset sources_1

launch_runs synth_1 -jobs 4
wait_on_run synth_1

if {[get_property STATUS [get_runs synth_1]] != "synth_design Complete!"} {
    puts "ERROR: Synthesis failed!"
    exit 1
}

launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1

if {[get_property STATUS [get_runs impl_1]] != "write_bitstream Complete!"} {
    puts "ERROR: Implementation failed!"
    exit 1
}

puts "Build completed successfully!"
puts "Bitstream: $proj_dir/$proj_name.runs/impl_1/tte_top.bit"
puts "HDF: $proj_dir/$proj_name.sdk/tte_system.hdf"
