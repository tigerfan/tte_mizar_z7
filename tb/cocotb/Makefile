SIM ?= icarus
TOPLEVEL_LANG = verilog

VERILOG_SOURCES = \
	$(RTL_DIR)/sim/xil_sim_stubs.sv \
	$(RTL_DIR)/tte_defs.sv \
	$(RTL_DIR)/util/odd_even_merge_sort.sv \
	$(RTL_DIR)/timestamp/precise_timestamp.sv \
	$(RTL_DIR)/clock_sync/local_clock_gen.sv \
	$(RTL_DIR)/clock_sync/sync_master_fsm.sv \
	$(RTL_DIR)/clock_sync/compression_master_fsm.sv \
	$(RTL_DIR)/clock_sync/sync_client_fsm.sv \
	$(RTL_DIR)/clock_sync/convergence_function.sv \
	$(RTL_DIR)/clock_sync/transparent_clock.sv \
	$(RTL_DIR)/mac_sublayer/frame_classifier.sv \
	$(RTL_DIR)/mac_sublayer/frame_parser.sv \
	$(RTL_DIR)/mac_sublayer/frame_encoder.sv \
	$(RTL_DIR)/traffic_sched/tt_scheduler.sv \
	$(RTL_DIR)/traffic_sched/rc_scheduler.sv \
	$(RTL_DIR)/traffic_sched/be_scheduler.sv \
	$(RTL_DIR)/traffic_sched/schedule_table.sv \
	$(RTL_DIR)/redundancy/redundancy_manager.sv \
	$(RTL_DIR)/diagnostics/diag_module.sv \
	$(RTL_DIR)/host_if/axi_lite_regs.sv \
	$(RTL_DIR)/top/pl_tte_engine.sv \
	$(RTL_DIR)/sim/tte_top_sim.sv

TOPLEVEL = tte_top_sim
MODULE = test_pl_engine

include $(shell cocotb-config --makefiles)/Makefile.sim
