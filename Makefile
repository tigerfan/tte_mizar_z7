.PHONY: sim sim-clock-sync sim-traffic sim-frame sim-convergence sim-redundancy sim-top
.PHONY: synth vivado-build vivado-sim sdk-build lint clean help
.PHONY: driver lib tools sw-all

PROJECT_NAME = tte_mizar_z7
FUSESOC = fusesoc
CORE = ::tte_mizar_z7:1.0.0

SIM_DIR = build/sim
SYNTH_DIR = build/synth

RTL_SRCS = $(shell find rtl -name '*.sv' -o -name '*.v')

help:
	@echo "TTE Mizar Z7 Build System"
	@echo "========================="
	@echo ""
	@echo "Simulation targets (cocotb + Verilator):"
	@echo "  sim-clock-sync    - Run clock synchronization tests"
	@echo "  sim-traffic       - Run traffic scheduler tests"
	@echo "  sim-frame         - Run frame classifier tests"
	@echo "  sim-convergence   - Run convergence function tests"
	@echo "  sim-redundancy    - Run redundancy management tests"
	@echo "  sim-top           - Run top-level integration tests"
	@echo "  sim-all           - Run all simulation tests"
	@echo ""
	@echo "Build targets:"
	@echo "  lint              - Run Verilator lint check"
	@echo "  synth             - Run FuseSoC Vivado synthesis"
	@echo "  vivado-build      - Run Vivado full build (TCL)"
	@echo "  vivado-sim        - Run Vivado behavioral simulation"
	@echo "  sdk-build         - Build SDK workspace (FSBL + app)"
	@echo ""
	@echo "Software targets:"
	@echo "  driver            - Build Linux kernel driver"
	@echo "  lib               - Build user-space library"
	@echo "  tools             - Build configuration tool"
	@echo "  sw-all            - Build all software"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean             - Clean build artifacts"
	@echo "  clean-all         - Clean everything including Vivado"

lint:
	$(FUSESOC) run --target=sim --tool=verilator $(CORE) --verilator_options="--lint-only"

sim-clock-sync:
	cd tb/cocotb && MODULE=test_clock_sync TOPLEVEL=pl_tte_engine TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-traffic:
	cd tb/cocotb && MODULE=test_traffic_scheduler TOPLEVEL=pl_tte_engine TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-frame:
	cd tb/cocotb && MODULE=test_frame_classifier TOPLEVEL=frame_classifier TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-convergence:
	cd tb/cocotb && MODULE=test_convergence TOPLEVEL=convergence_function TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-redundancy:
	cd tb/cocotb && MODULE=test_redundancy TOPLEVEL=tt_redundancy TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-top:
	cd tb/cocotb && MODULE=test_tte_top TOPLEVEL=tte_top TOPLEVEL_LANG=verilog \
		VERILOG_SOURCES="$(RTL_SRCS)" \
		cocotb-run --simulator=verilator --timescale=1ns/1ps

sim-all: sim-clock-sync sim-traffic sim-frame sim-convergence sim-redundancy sim-top

synth:
	$(FUSESOC) run --target=synth $(CORE)

vivado-build:
	vivado -mode batch -source scripts/vivado_build.tcl

vivado-sim:
	vivado -mode batch -source scripts/vivado_sim.tcl

sdk-build:
	xsct scripts/sdk_build.tcl

driver:
	$(MAKE) -C sw/driver

lib:
	$(MAKE) -C sw/lib

tools: lib
	$(MAKE) -C sw/tools

sw-all: driver lib tools

clean:
	rm -rf build/ __pycache__ *.pyc results.xml
	find . -name "*.pyc" -delete
	find . -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true

clean-all: clean
	rm -rf build/vivado build/sdk_workspace
	$(MAKE) -C sw/driver clean
	$(MAKE) -C sw/lib clean
	$(MAKE) -C sw/tools clean
