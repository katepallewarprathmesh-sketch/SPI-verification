#!/bin/bash

###############################################################################
# SPI Verification Simulation Script
# Compiles and runs SPI protocol verification testbench
###############################################################################

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Simulation parameters
SIMULATOR=${1:-"xsim"}  # Default simulator: xsim (Vivado), can also use "vcs", "modelsim"
TEST_NAME=${2:-"spi_basic_test"}
DUMP_WAVES=${3:-"0"}

# Paths
TESTBENCH_DIR="testbench"
RTL_DIR="rtl"
TEST_DIR="test"
SIM_DIR="sim"
WORK_DIR="${SIM_DIR}/work"

echo -e "${YELLOW}=== SPI Protocol Verification ===${NC}"
echo "Simulator: $SIMULATOR"
echo "Test: $TEST_NAME"
echo "Dump Waves: $DUMP_WAVES"

# Create work directory
mkdir -p $WORK_DIR

case $SIMULATOR in
    xsim)
        echo -e "${YELLOW}Compiling with Vivado xsim...${NC}"
        
        # Compile with xvlog
        cd $WORK_DIR
        xvlog -sv \
            ../../$TESTBENCH_DIR/spi_interface.sv \
            ../../$RTL_DIR/spi_master.sv \
            ../../$RTL_DIR/spi_slave.sv \
            ../../$TESTBENCH_DIR/spi_assertions_coverage.sv \
            ../../$TESTBENCH_DIR/spi_pkg.sv \
            ../../$TEST_DIR/spi_tests.sv \
            ../../$TESTBENCH_DIR/top_tb.sv
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}Compilation successful${NC}"
            
            # Elaborate and run
            if [ "$DUMP_WAVES" == "1" ]; then
                xelab -debug typical top_tb -s sim_snapshot
            else
                xelab top_tb -s sim_snapshot
            fi
            
            if [ $? -eq 0 ]; then
                echo -e "${GREEN}Elaboration successful${NC}"
                echo -e "${YELLOW}Running simulation...${NC}"
                
                # Run simulation with test name
                if [ "$DUMP_WAVES" == "1" ]; then
                    xsim sim_snapshot -R -tclbatch run.tcl -testplusarg +UVM_TESTNAME=$TEST_NAME
                else
                    xsim sim_snapshot -R -testplusarg +UVM_TESTNAME=$TEST_NAME
                fi
            else
                echo -e "${RED}Elaboration failed${NC}"
                exit 1
            fi
        else
            echo -e "${RED}Compilation failed${NC}"
            exit 1
        fi
        ;;
        
    vcs)
        echo -e "${YELLOW}Compiling with Synopsys VCS...${NC}"
        
        cd $WORK_DIR
        vcs -full64 -sverilog -timescale=1ns/1ps \
            +incdir+../../$TESTBENCH_DIR \
            -f filelist.txt \
            ../../$TESTBENCH_DIR/top_tb.sv \
            -top top_tb
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}Compilation successful${NC}"
            
            if [ "$DUMP_WAVES" == "1" ]; then
                ./simv +UVM_TESTNAME=$TEST_NAME +vcd
            else
                ./simv +UVM_TESTNAME=$TEST_NAME
            fi
        else
            echo -e "${RED}Compilation failed${NC}"
            exit 1
        fi
        ;;
        
    modelsim)
        echo -e "${YELLOW}Compiling with ModelSim/QuestaSim...${NC}"
        
        cd $WORK_DIR
        vlib work
        vmap work ./work
        
        vlog -sv \
            ../../$TESTBENCH_DIR/spi_interface.sv \
            ../../$RTL_DIR/spi_master.sv \
            ../../$RTL_DIR/spi_slave.sv \
            ../../$TESTBENCH_DIR/spi_assertions_coverage.sv \
            ../../$TESTBENCH_DIR/spi_pkg.sv \
            ../../$TEST_DIR/spi_tests.sv \
            ../../$TESTBENCH_DIR/top_tb.sv
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}Compilation successful${NC}"
            
            if [ "$DUMP_WAVES" == "1" ]; then
                vsim -batch -do "add wave -r *; run -all; quit" top_tb
            else
                vsim -batch -do "run -all; quit" top_tb
            fi
        else
            echo -e "${RED}Compilation failed${NC}"
            exit 1
        fi
        ;;
        
    *)
        echo -e "${RED}Unknown simulator: $SIMULATOR${NC}"
        echo "Supported simulators: xsim, vcs, modelsim"
        exit 1
        ;;
esac

echo -e "${GREEN}=== Simulation Complete ===${NC}"
