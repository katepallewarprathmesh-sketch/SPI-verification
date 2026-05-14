## SPI Verification Implementation Guide

### Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                      Testbench (top_tb.sv)                  │
├─────────────────────────────────────────────────────────────┤
│  ┌──────────────────┐          ┌──────────────────────┐     │
│  │  UVM Test Layer  │          │   DUT Modules        │     │
│  ├──────────────────┤          ├──────────────────────┤     │
│  │ spi_basic_test   │          │  spi_master.sv       │     │
│  │ spi_modes_test   │  ◄────►  │  spi_slave.sv        │     │
│  │ spi_stress_test  │          │                      │     │
│  └──────────────────┘          └──────────────────────┘     │
│         ▲                              ▲                     │
│         │                              │                     │
│  ┌──────────────────────────────────────────────────────┐   │
│  │   Verification Environment (spi_env)                │   │
│  ├──────────────────────────────────────────────────────┤   │
│  │  ┌──────────────┐        ┌──────────────────────┐  │   │
│  │  │   Agent      │        │    Scoreboard        │  │   │
│  │  ├──────────────┤        ├──────────────────────┤  │   │
│  │  │ - Sequencer  │        │ - Compare MOSI/MISO │  │   │
│  │  │ - Driver     │        │ - Match/Mismatch    │  │   │
│  │  │ - Monitor    │        │ - Error reporting    │  │   │
│  │  └──────────────┘        └──────────────────────┘  │   │
│  └──────────────────────────────────────────────────────┘   │
│         │                                                     │
│  ┌──────────────────────────────────────────────────────┐   │
│  │   SVA Assertions & Coverage (Optional)              │   │
│  │   - Protocol checking                               │   │
│  │   - Functional coverage collection                  │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### Component Details

#### 1. SPI Interface (spi_interface.sv)

**Purpose**: Defines SPI protocol signals and modports

```systemverilog
// Create interface
spi_interface #(.DATA_WIDTH(8)) spi_if (clk, rst_n);

// Connect to DUT
spi_master master_inst (.spi(spi_if.master), ...);
spi_slave slave_inst (.spi(spi_if.slave), ...);

// Connect to monitor
spi_monitor monitor_inst (.spi_vif(spi_if.monitor), ...);
```

**Key Modports**:
- `master`: Drives SCLK, MOSI, CS_N; reads MISO
- `slave`: Reads SCLK, MOSI, CS_N; drives MISO
- `monitor`: Reads all signals (observation only)

#### 2. SPI Master (rtl/spi_master.sv)

**Architecture**:

```
User Control → [Shift Register] → SPI Signals
     ▲              │
     └──────────────┴─ Clock Generator
```

**Key Modules**:
```systemverilog
module spi_master #(
    parameter DATA_WIDTH = 8,
    parameter CLOCK_DIV = 4,
    parameter MODE = 0,
    parameter LSB_FIRST = 0
)
```

**Interface**:
- `start_transfer`: Initiates transmission
- `data_out[7:0]`: Output data
- `data_in[7:0]`: Received data
- `transfer_done`: Completion indicator

**Operation**:
1. Wait for `start_transfer` assertion
2. Load `data_out` into shift register
3. Generate SPI clock per MODE
4. Clock data out on MOSI
5. Sample MISO on appropriate edge
6. Repeat for 8 bits
7. Assert `transfer_done`

#### 3. SPI Slave (rtl/spi_slave.sv)

**Architecture**:

```
SPI Signals → [Clock Sync] → [Shift Register] → User Control
```

**Key Modules**:
```systemverilog
module spi_slave #(
    parameter DATA_WIDTH = 8,
    parameter MODE = 0,
    parameter LSB_FIRST = 0
)
```

**Interface**:
- `data_out[7:0]`: Output data
- `data_in[7:0]`: Received data
- `transfer_done`: Completion indicator

**Operation**:
1. Monitor CS falling edge
2. Load `data_out` into shift register
3. Synchronize incoming SCLK
4. Sample MOSI per MODE
5. Place MISO bits
6. Detect CS rising edge
7. Assert `transfer_done`

#### 4. UVM Verification Package (testbench/spi_pkg.sv)

**Class Hierarchy**:

```
uvm_sequence_item
    └─ spi_transaction
    └─ spi_monitor_transaction

uvm_component
    ├─ spi_driver
    ├─ spi_monitor
    ├─ spi_scoreboard
    ├─ spi_agent
    └─ spi_env

uvm_test
    └─ spi_base_test
```

**Transaction Definition**:
```systemverilog
class spi_transaction extends uvm_sequence_item;
    rand bit [DATA_WIDTH-1:0] mosi_data;
    rand bit [DATA_WIDTH-1:0] miso_data;
    rand bit [1:0] spi_mode;
    rand bit lsb_first;
    rand bit [15:0] inter_frame_delay;
endclass
```

**Driver Implementation**:
```systemverilog
class spi_driver extends uvm_driver #(spi_transaction);
    virtual spi_interface.master spi_vif;
    
    task run_phase(uvm_phase phase);
        forever begin
            seq_item_port.get_next_item(req);
            execute_transaction(req);
            seq_item_port.item_done();
        end
    endtask
endclass
```

**Monitor Implementation**:
```systemverilog
class spi_monitor extends uvm_monitor;
    virtual spi_interface.monitor spi_vif;
    uvm_analysis_port #(spi_monitor_transaction) ap;
    
    task run_phase(uvm_phase phase);
        forever begin
            collect_transfer();
            ap.write(captured_txn);
        end
    endtask
endclass
```

**Scoreboard Implementation**:
```systemverilog
class spi_scoreboard extends uvm_scoreboard;
    uvm_tlm_analysis_fifo #(spi_monitor_transaction) monitor_fifo;
    
    task run_phase(uvm_phase phase);
        forever begin
            monitor_fifo.get(txn);
            compare_data(txn);
        end
    endtask
endclass
```

#### 5. Test Sequences (test/spi_tests.sv)

**Base Sequence**:
```systemverilog
class spi_base_sequence extends uvm_sequence #(spi_transaction);
    // Provides common functionality
endclass
```

**Derived Sequences**:
```systemverilog
class spi_single_transfer_sequence extends spi_base_sequence;
    task body();
        // Single transaction generation
    endtask
endclass

class spi_multiple_transfer_sequence extends spi_base_sequence;
    task body();
        // Multiple transactions
    endtask
endclass
```

**Test Case Example**:
```systemverilog
class spi_basic_test extends spi_base_test;
    task run_phase(uvm_phase phase);
        spi_single_transfer_sequence seq;
        
        phase.raise_objection(this);
        seq = spi_single_transfer_sequence::type_id::create("seq");
        seq.start(env.agent.sequencer);
        phase.drop_objection(this);
    endtask
endclass
```

### Configuration and Customization

#### Adding New Test

1. **Create Sequence** (in test/spi_tests.sv):
```systemverilog
class my_test_sequence extends spi_base_sequence;
    `uvm_object_utils(my_test_sequence)
    
    task body();
        spi_transaction txn;
        txn = spi_transaction::type_id::create("txn");
        // Generate stimulus
        start_item(txn);
        txn.randomize();
        finish_item(txn);
    endtask
endclass
```

2. **Create Test** (in test/spi_tests.sv):
```systemverilog
class my_test extends spi_base_test;
    `uvm_component_utils(my_test)
    
    task run_phase(uvm_phase phase);
        my_test_sequence seq;
        phase.raise_objection(this);
        seq = my_test_sequence::type_id::create("seq");
        seq.start(env.agent.sequencer);
        phase.drop_objection(this);
    endtask
endclass
```

3. **Register Test** (in testbench/top_tb.sv):
```systemverilog
initial begin
    uvm_config_db#(virtual spi_interface.master)::set(...);
    run_test("my_test");  // Specify test name
end
```

#### Changing SPI Mode

Edit in testbench/top_tb.sv:
```systemverilog
spi_master #(
    .DATA_WIDTH(8),
    .CLOCK_DIV(4),
    .MODE(2),  // Change to mode 2 (CPOL=1, CPHA=0)
    .LSB_FIRST(0)
) master_inst (...);
```

#### Adjusting Clock Frequency

```systemverilog
parameter CLOCK_DIV = 2;  // Faster SPI clock
parameter CLOCK_DIV = 8;  // Slower SPI clock

// Formula: SPI_clock = System_clock / (2 * CLOCK_DIV)
// With 100MHz system: CLOCK_DIV=4 gives 12.5MHz SPI
```

### Simulation Flow

```
1. Start Simulation
   ↓
2. Build Phase
   - Create testbench components
   - Connect ports
   ↓
3. Configuration Phase
   - Set virtual interfaces
   - Configure parameters
   ↓
4. Elaboration Phase
   - Print topology
   ↓
5. Run Phase
   - Reset DUT
   - Run test sequences
   - Monitor transactions
   - Check results
   ↓
6. Report Phase
   - Print coverage statistics
   - Report pass/fail
   ↓
7. End Simulation
```

### Debug Techniques

#### 1. Enable Verbose Output
```bash
make sim SIMULATOR=xsim TEST=spi_basic_test UVM_VERBOSITY=UVM_HIGH
```

#### 2. Add Debug Prints in Driver
```systemverilog
task execute_transaction(spi_transaction txn);
    `uvm_info("DRIVER", 
        $sformatf("Executing transfer: MOSI=0x%0h, MISO=0x%0h",
                  txn.mosi_data, txn.miso_data), 
        UVM_MEDIUM)
    // Execute transaction
endtask
```

#### 3. Monitor Waveforms
```bash
make waves SIMULATOR=xsim TEST=spi_basic_test
gtkwave sim/spi_verification.vcd &
```

#### 4. Check Assertions
Add `+cover=all` to xsim to enable coverage:
```bash
xsim sim_snapshot -R +cover=all -testplusarg +UVM_TESTNAME=spi_basic_test
```

### Performance Optimization

#### Simulation Speed Up
1. **Reduce CLOCK_DIV**: Speeds up SPI operations
2. **Reduce test duration**: Fewer transactions
3. **Disable waveform dumping**: Use only when debugging
4. **Parallel simulation**: VCS with `–parallel` flag

#### Memory Optimization
1. **Disable coverage collection**: Remove spi_assertions_coverage
2. **Limit transaction logging**: Reduce UVM_VERBOSITY
3. **Use bin files**: For waveforms instead of VCD

### Common Modifications

#### Support 16-bit Data
```systemverilog
// In testbench/top_tb.sv
parameter DATA_WIDTH = 16;

// Update spi_pkg.sv
parameter int DATA_WIDTH = 16;

// Modify transactions
rand bit [15:0] mosi_data;
rand bit [15:0] miso_data;
```

#### Add Multi-Slave Support
1. Create separate slave instances
2. Tie to different CS_N lines
3. Modify monitor to handle multiple CS
4. Create scenarios for slave selection

#### Implement DPI-C Stimulus
```systemverilog
import "DPI-C" function void c_generate_stimulus(
    input bit [7:0] data,
    output bit [7:0] result
);
```

### Troubleshooting Common Issues

**Issue**: Scoreboard mismatches
**Solution**: Check monitor data capture timing, verify SCLK edges

**Issue**: Timeout errors
**Solution**: Increase simulation timeout, check for deadlocks

**Issue**: Assertion failures
**Solution**: Review timing margins, check MODE configuration

**Issue**: Low coverage
**Solution**: Add more test scenarios, verify coverage triggers
