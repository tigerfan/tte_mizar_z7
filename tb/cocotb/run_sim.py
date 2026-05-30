import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from cocotb_test.simulator import run

RTL_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "rtl"))

sources = [
    os.path.join(RTL_DIR, "sim", "xil_sim_stubs.sv"),
    os.path.join(RTL_DIR, "tte_defs.sv"),
    os.path.join(RTL_DIR, "util", "odd_even_merge_sort.sv"),
    os.path.join(RTL_DIR, "util", "fifo_sync.sv"),
    os.path.join(RTL_DIR, "util", "led_status.sv"),
    os.path.join(RTL_DIR, "util", "key_control.sv"),
    os.path.join(RTL_DIR, "timestamp", "precise_timestamp.sv"),
    os.path.join(RTL_DIR, "clock_sync", "sync_role_config.sv"),
    os.path.join(RTL_DIR, "clock_sync", "sync_master_fsm.sv"),
    os.path.join(RTL_DIR, "clock_sync", "compression_master_fsm.sv"),
    os.path.join(RTL_DIR, "clock_sync", "sync_client_fsm.sv"),
    os.path.join(RTL_DIR, "clock_sync", "convergence_function.sv"),
    os.path.join(RTL_DIR, "clock_sync", "transparent_clock.sv"),
    os.path.join(RTL_DIR, "clock_sync", "pcf_handler.sv"),
    os.path.join(RTL_DIR, "clock_sync", "clique_detection.sv"),
    os.path.join(RTL_DIR, "clock_sync", "local_clock_adjust.sv"),
    os.path.join(RTL_DIR, "mac_sublayer", "frame_classifier.sv"),
    os.path.join(RTL_DIR, "mac_sublayer", "frame_parser.sv"),
    os.path.join(RTL_DIR, "mac_sublayer", "crc_engine.sv"),
    os.path.join(RTL_DIR, "mac_sublayer", "frame_assembler.sv"),
    os.path.join(RTL_DIR, "mac_sublayer", "vl_processor.sv"),
    os.path.join(RTL_DIR, "traffic_sched", "tt_scheduler.sv"),
    os.path.join(RTL_DIR, "traffic_sched", "rc_policer.sv"),
    os.path.join(RTL_DIR, "traffic_sched", "be_handler.sv"),
    os.path.join(RTL_DIR, "traffic_sched", "schedule_table.sv"),
    os.path.join(RTL_DIR, "traffic_sched", "integration_cycle_counter.sv"),
    os.path.join(RTL_DIR, "redundancy", "channel_manager.sv"),
    os.path.join(RTL_DIR, "redundancy", "tt_redundancy.sv"),
    os.path.join(RTL_DIR, "redundancy", "rc_redundancy.sv"),
    os.path.join(RTL_DIR, "diagnostics", "sync_diagnostics.sv"),
    os.path.join(RTL_DIR, "diagnostics", "error_management.sv"),
    os.path.join(RTL_DIR, "diagnostics", "traffic_diagnostics.sv"),
    os.path.join(RTL_DIR, "host_if", "axi_lite_regs.sv"),
    os.path.join(RTL_DIR, "host_if", "rx_data_path.sv"),
    os.path.join(RTL_DIR, "host_if", "tx_data_path.sv"),
    os.path.join(RTL_DIR, "clocking", "mmcm_wrapper.sv"),
    os.path.join(RTL_DIR, "phy_if", "mdio_if.sv"),
    os.path.join(RTL_DIR, "phy_if", "rgmii_rx.sv"),
    os.path.join(RTL_DIR, "phy_if", "rgmii_tx.sv"),
    os.path.join(RTL_DIR, "top", "pl_tte_engine.sv"),
    os.path.join(RTL_DIR, "sim", "tte_top_sim.sv"),
]


def main():
    run(
        verilog_sources=sources,
        toplevel="tte_top_sim",
        module="test_pl_engine",
        simulator="icarus",
        timescale="1ns/1ps",
    )


if __name__ == "__main__":
    main()
