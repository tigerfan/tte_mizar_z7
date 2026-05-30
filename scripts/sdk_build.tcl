set ws_dir [file normalize ./build/sdk_workspace]
set hdf_file [file normalize ./build/vivado/tte_mizar_z7.sdk/tte_system.hdf]

if {[file exists $hdf_file]} {
    setws $ws_dir
    createhw -name tte_hw -hwspec $hdf_file
    createapp -name tte_fsbl -app {Zynq FSBL} -hwproject tte_hw -proc ps7_cortexa9_0
    createapp -name tte_app -app {Empty Application} -hwproject tte_hw -proc ps7_cortexa9_0 -os standalone

    importsources -name tte_app -path [file normalize ./sw/standalone]

    projects -build -type all
} else {
    puts "ERROR: HDF file not found at $hdf_file"
    puts "Please run Vivado build first to generate the HDF file."
    exit 1
}
