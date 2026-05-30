set part xc7z020clg400-1
set proj_dir [file normalize ./build/vivado_sim]
set src_dir  [file normalize ./rtl]

create_project sim_project $proj_dir -part $part -force

add_files [glob $src_dir/**/*.sv]
add_files [glob $src_dir/**/*.v]

update_compile_order -fileset sources_1

set_property top tte_top [current_fileset]
set_property top_lib xil_defaultlib [current_fileset]

launch_simulation

run 10 us
