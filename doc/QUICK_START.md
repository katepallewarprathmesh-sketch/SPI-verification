## Quick Start Guide

### Prerequisites
- Vivado 2021.1+ OR Synopsys VCS 2018.06+ OR ModelSim/QuestaSim 2020.1+
- SystemVerilog compiler
- 500MB+ disk space
- Bash shell

### 5-Minute Setup

#### Step 1: Navigate to Project
```bash
cd /workspaces/SPI-verification
```

#### Step 2: Run Basic Test
```bash
cd sim
make sim SIMULATOR=xsim TEST=spi_basic_test
```

That's it! The simulation should complete with a PASS result.

### What Just Happened?

1. **Compilation**: Compiled all SystemVerilog files
2. **Elaboration**: Built design hierarchy
3. **Simulation**: Ran SPI basic test
4. **Reporting**: Printed test results

### Available Commands

```bash
# Run any available test
make sim TEST=<test_name>

# See available tests:
# - spi_basic_test
# - spi_multiple_test
# - spi_modes_test
# - spi_edge_cases_test
# - spi_stress_test

# Generate waveforms (opens GTKWave)
make waves TEST=spi_basic_test

# Change simulator
make sim SIMULATOR=vcs TEST=spi_basic_test
make sim SIMULATOR=modelsim TEST=spi_basic_test

# Clean up
make clean
```

### Understanding the Results

**Success Output**:
```
PASS: MOSI=0xa5, MISO=0x5a
Matches: 1, Mismatches: 0
[Test PASSED]
```

**Failure Output**:
```
FAIL: Expected MOSI=0xa5, got 0x00
Matches: 0, Mismatches: 1
[Test FAILED]
```

### Next Steps

1. **Run All Tests**:
   ```bash
   for test in spi_basic_test spi_modes_test spi_stress_test; do
       make sim TEST=$test
   done
   ```

2. **View Waveforms**:
   ```bash
   make waves TEST=spi_basic_test
   # Opens waveform viewer with signals visualization
   ```

3. **Modify Tests**:
   - Edit `test/spi_tests.sv` to add custom sequences
   - Modify `rtl/spi_master.sv` or `rtl/spi_slave.sv` to change behavior

4. **Configure Parameters**:
   - Edit `testbench/top_tb.sv` to change DATA_WIDTH, CLOCK_DIV, MODE

### File Overview

| File | Purpose |
|------|---------|
| `rtl/spi_master.sv` | SPI master implementation |
| `rtl/spi_slave.sv` | SPI slave implementation |
| `testbench/spi_interface.sv` | Protocol interface definition |
| `testbench/spi_pkg.sv` | UVM verification components |
| `test/spi_tests.sv` | Test cases and sequences |
| `testbench/top_tb.sv` | Top-level testbench |

### Common Tasks

#### Run specific test with 2MB data transfer
1. Edit `test/spi_tests.sv`
2. Modify `num_transfers` constraint
3. Run with `make sim TEST=spi_multiple_test`

#### Test different SPI mode
1. Edit `testbench/top_tb.sv`
2. Change `.MODE(0)` to desired mode (0-3)
3. Run tests

#### Add custom data pattern
1. Create new sequence in `test/spi_tests.sv`
2. Override `randomize()` or use `rand` with constraints
3. Create test case that uses sequence

### Troubleshooting

**"Command not found: make"**
→ Install GNU make: `sudo apt-get install make`

**"No such file or directory: sim/work"**
→ Run `mkdir -p sim/work` first

**Compilation errors**
→ Check simulator installation and path
→ Ensure Vivado/VCS is in PATH: `export PATH=$PATH:/path/to/vivado/bin`

**Test fails with timeout**
→ Check simulation logs for errors
→ Try with smaller test: `TEST=spi_basic_test`

### Performance Tips

- **Faster compilation**: Use VCS instead of xsim
- **Faster simulation**: Reduce inter_frame_delay in transactions
- **Faster iteration**: Disable waveform dumping (default OFF)

### Need Help?

1. Check `doc/TEST_PLAN.md` for test descriptions
2. Review `doc/PROTOCOL_SPECIFICATION.md` for SPI protocol details
3. See `doc/IMPLEMENTATION_GUIDE.md` for architecture details
4. Read `README.md` for comprehensive documentation

### Advanced Usage

```bash
# Run with verbose output
make sim TEST=spi_basic_test UVM_VERBOSITY=UVM_HIGH

# Run multiple tests in sequence
make sim TEST=spi_basic_test && \
make sim TEST=spi_modes_test && \
make sim TEST=spi_stress_test

# Profile simulation
time make sim TEST=spi_basic_test

# Clean then rebuild everything
make clean && make all
```

### Key Concepts

**Sequence**: Generates stimulus (MOSI/MISO data)
**Driver**: Applies stimulus to DUT (via SPI interface)
**Monitor**: Captures protocol activity
**Scoreboard**: Compares expected vs actual results
**Agent**: Contains driver and monitor
**Environment**: Contains agent and scoreboard

### Testing Workflow

```
1. Write sequence (stimulus pattern)
2. Create test that runs sequence
3. Run simulation
4. Check scoreboard results
5. Review waveforms if needed
6. Iterate on design/testbench
```

### File Locations

```
~/SPI-verification/
├── rtl/           # Design files (.sv)
├── testbench/     # Verification components (.sv)
├── test/          # Test cases (.sv)
├── sim/           # Simulation directory
│   ├── work/      # Simulation artifacts
│   └── Makefile   # Build automation
└── doc/           # Documentation (.md)
```

---
**Still have questions?** See the comprehensive README.md or contact support.
