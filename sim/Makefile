# SPI Verification Makefile
# Supports multiple simulators: xsim (default), vcs, modelsim

.PHONY: all clean compile run help sim waves

# Simulator selection
SIMULATOR ?= xsim
TEST ?= spi_basic_test
WAVES ?= 0

# Directories
TESTBENCH_DIR := testbench
RTL_DIR := rtl
TEST_DIR := test
SIM_DIR := sim
WORK_DIR := $(SIM_DIR)/work

# Source files
RTL_SOURCES := $(RTL_DIR)/spi_master.sv $(RTL_DIR)/spi_slave.sv
TB_SOURCES := $(TESTBENCH_DIR)/spi_interface.sv \
              $(TESTBENCH_DIR)/spi_assertions_coverage.sv \
              $(TESTBENCH_DIR)/spi_pkg.sv \
              $(TEST_DIR)/spi_tests.sv \
              $(TESTBENCH_DIR)/top_tb.sv

ALL_SOURCES := $(RTL_SOURCES) $(TB_SOURCES)

# Colors
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[1;33m
NC := \033[0m

help:
	@echo "SPI Verification Testbench"
	@echo "Usage: make [target] [SIMULATOR=<sim>] [TEST=<test>] [WAVES=<0|1>]"
	@echo ""
	@echo "Targets:"
	@echo "  all        - Compile and elaborate"
	@echo "  compile    - Compile sources"
	@echo "  elaborate  - Elaborate design"
	@echo "  run        - Run simulation"
	@echo "  sim        - Compile, elaborate, and run"
	@echo "  waves      - Run with waveform dumping"
	@echo "  clean      - Remove generated files"
	@echo ""
	@echo "Options:"
	@echo "  SIMULATOR  - xsim (default), vcs, modelsim"
	@echo "  TEST       - Test name (default: spi_basic_test)"
	@echo "  WAVES      - 1 to dump waveforms (default: 0)"
	@echo ""
	@echo "Examples:"
	@echo "  make sim SIMULATOR=xsim TEST=spi_basic_test"
	@echo "  make waves SIMULATOR=vcs"
	@echo "  make clean"

all: $(WORK_DIR) compile elaborate
	@echo -e "$(GREEN)Build complete$(NC)"

$(WORK_DIR):
	@mkdir -p $(WORK_DIR)

compile: $(WORK_DIR)
	@echo -e "$(YELLOW)Compiling with $(SIMULATOR)...$(NC)"
ifeq ($(SIMULATOR), xsim)
	@cd $(WORK_DIR) && xvlog -sv $(addprefix ../../, $(ALL_SOURCES))
else ifeq ($(SIMULATOR), vcs)
	@cd $(WORK_DIR) && vcs -full64 -sverilog -timescale=1ns/1ps \
		$(addprefix ../../, $(ALL_SOURCES)) -top top_tb
else ifeq ($(SIMULATOR), modelsim)
	@cd $(WORK_DIR) && vlib work && vmap work ./work && \
		vlog -sv $(addprefix ../../, $(ALL_SOURCES))
endif
	@echo -e "$(GREEN)Compilation successful$(NC)"

elaborate:
ifeq ($(SIMULATOR), xsim)
	@echo -e "$(YELLOW)Elaborating with xsim...$(NC)"
	@cd $(WORK_DIR) && xelab top_tb -s sim_snapshot
	@echo -e "$(GREEN)Elaboration successful$(NC)"
else
	@echo "Elaboration not needed for $(SIMULATOR)"
endif

run:
ifeq ($(SIMULATOR), xsim)
	@echo -e "$(YELLOW)Running xsim simulation...$(NC)"
	@cd $(WORK_DIR) && xsim sim_snapshot -R -testplusarg +UVM_TESTNAME=$(TEST)
else ifeq ($(SIMULATOR), vcs)
	@echo -e "$(YELLOW)Running VCS simulation...$(NC)"
	@cd $(WORK_DIR) && ./simv +UVM_TESTNAME=$(TEST)
else ifeq ($(SIMULATOR), modelsim)
	@echo -e "$(YELLOW)Running ModelSim simulation...$(NC)"
	@cd $(WORK_DIR) && vsim -batch -do "run -all; quit" top_tb
endif

sim: all run
	@echo -e "$(GREEN)Simulation complete$(NC)"

waves:
	@$(MAKE) sim WAVES=1
	@echo -e "$(GREEN)Waveforms available in $(SIM_DIR)/spi_verification.vcd$(NC)"

clean:
	@echo -e "$(YELLOW)Cleaning up...$(NC)"
	@rm -rf $(WORK_DIR)
	@rm -rf $(SIM_DIR)/.Xil
	@rm -rf $(SIM_DIR)/xsim.dir
	@rm -f $(SIM_DIR)/spi_verification.vcd
	@rm -f $(SIM_DIR)/*.log
	@rm -f $(SIM_DIR)/*.pb
	@echo -e "$(GREEN)Cleanup complete$(NC)"

.PHONY: help all compile elaborate run sim waves clean
