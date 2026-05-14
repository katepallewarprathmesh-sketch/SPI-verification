///////////////////////////////////////////////////////////////////////////////
// SPI Verification Package
// Contains UVM components for SPI protocol verification
///////////////////////////////////////////////////////////////////////////////

`ifndef SPI_PKG
`define SPI_PKG

package spi_pkg;
    import uvm_pkg::*;
    
    `include "uvm_macros.svh"
    
    parameter int DATA_WIDTH = 8;
    parameter int CLOCK_DIV = 4;
    
    // =====================================================================
    // SPI Transaction
    // =====================================================================
    class spi_transaction extends uvm_sequence_item;
        
        rand bit [DATA_WIDTH-1:0]   mosi_data;
        rand bit [DATA_WIDTH-1:0]   miso_data;
        rand bit [1:0]              spi_mode;
        rand bit                    lsb_first;
        rand bit [15:0]             inter_frame_delay;
        
        constraint valid_mode {
            spi_mode inside {[0:3]};
        }
        
        constraint reasonable_delay {
            inter_frame_delay <= 1000;
        }
        
        `uvm_object_utils_begin(spi_transaction)
            `uvm_field_int(mosi_data, UVM_ALL_ON)
            `uvm_field_int(miso_data, UVM_ALL_ON)
            `uvm_field_int(spi_mode, UVM_ALL_ON)
            `uvm_field_int(lsb_first, UVM_ALL_ON)
            `uvm_field_int(inter_frame_delay, UVM_ALL_ON)
        `uvm_object_utils_end
        
        function new(string name = "spi_transaction");
            super.new(name);
        endfunction
        
    endclass
    
    // =====================================================================
    // SPI Monitor Transaction
    // =====================================================================
    class spi_monitor_transaction extends uvm_sequence_item;
        
        bit [DATA_WIDTH-1:0]   mosi_captured;
        bit [DATA_WIDTH-1:0]   miso_captured;
        int                    transfer_cycle_count;
        
        `uvm_object_utils_begin(spi_monitor_transaction)
            `uvm_field_int(mosi_captured, UVM_ALL_ON)
            `uvm_field_int(miso_captured, UVM_ALL_ON)
            `uvm_field_int(transfer_cycle_count, UVM_ALL_ON)
        `uvm_object_utils_end
        
        function new(string name = "spi_monitor_transaction");
            super.new(name);
            transfer_cycle_count = 0;
        endfunction
        
    endclass
    
    // =====================================================================
    // SPI Driver
    // =====================================================================
    class spi_driver extends uvm_driver #(spi_transaction);
        
        virtual spi_interface.master spi_vif;
        
        `uvm_component_utils(spi_driver)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual spi_interface.master)::get(this, "", "spi_vif", spi_vif))
                `uvm_fatal("SPI_DRIVER", "Virtual interface not found")
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_transaction req, rsp;
            
            spi_vif.cs_n <= 1;
            spi_vif.sclk <= 0;
            spi_vif.mosi <= 0;
            
            forever begin
                seq_item_port.get_next_item(req);
                
                // Wait for inter-frame delay
                repeat(req.inter_frame_delay) @(posedge spi_vif.clk);
                
                // Execute transaction
                execute_transaction(req);
                
                rsp = spi_transaction::type_id::create("rsp");
                rsp.copy(req);
                seq_item_port.item_done(rsp);
            end
        endtask
        
        task execute_transaction(spi_transaction txn);
            // Transaction execution handled by DUT (Master)
            // Driver monitors completion
            for (int i = 0; i < 1000; i++) begin
                @(posedge spi_vif.clk);
            end
        endtask
        
    endclass
    
    // =====================================================================
    // SPI Monitor
    // =====================================================================
    class spi_monitor extends uvm_monitor;
        
        virtual spi_interface.monitor spi_vif;
        uvm_analysis_port #(spi_monitor_transaction) ap;
        
        `uvm_component_utils(spi_monitor)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
            ap = new("ap", this);
        endfunction
        
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual spi_interface.monitor)::get(this, "", "spi_vif", spi_vif))
                `uvm_fatal("SPI_MONITOR", "Virtual interface not found")
        endfunction
        
        task run_phase(uvm_phase phase);
            forever begin
                collect_transfer();
            end
        endtask
        
        task collect_transfer();
            spi_monitor_transaction txn;
            bit [DATA_WIDTH-1:0] mosi_data, miso_data;
            int cycle_count;
            
            // Wait for CS falling edge
            wait(!spi_vif.cs_n);
            
            txn = spi_monitor_transaction::type_id::create("txn");
            mosi_data = 0;
            miso_data = 0;
            cycle_count = 0;
            
            // Capture data while CS is low
            while (!spi_vif.cs_n) begin
                @(posedge spi_vif.sclk);
                mosi_data = {mosi_data[DATA_WIDTH-2:0], spi_vif.mosi};
                miso_data = {miso_data[DATA_WIDTH-2:0], spi_vif.miso};
                cycle_count++;
                
                if (cycle_count >= DATA_WIDTH)
                    break;
            end
            
            // Wait for CS rising edge
            wait(spi_vif.cs_n);
            
            txn.mosi_captured = mosi_data;
            txn.miso_captured = miso_data;
            txn.transfer_cycle_count = cycle_count;
            
            ap.write(txn);
        endtask
        
    endclass
    
    // =====================================================================
    // SPI Scoreboard
    // =====================================================================
    class spi_scoreboard extends uvm_scoreboard;
        
        uvm_tlm_analysis_fifo #(spi_monitor_transaction) monitor_fifo;
        
        int matches = 0;
        int mismatches = 0;
        bit [DATA_WIDTH-1:0] expected_mosi;
        bit [DATA_WIDTH-1:0] expected_miso;
        
        `uvm_component_utils(spi_scoreboard)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
            monitor_fifo = new("monitor_fifo", this);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_monitor_transaction txn;
            
            forever begin
                monitor_fifo.get(txn);
                
                // Compare captured data
                if (txn.mosi_captured == expected_mosi && 
                    txn.miso_captured == expected_miso) begin
                    `uvm_info("SPI_SCOREBOARD", 
                        $sformatf("PASS: MOSI=0x%0h, MISO=0x%0h", 
                                  txn.mosi_captured, txn.miso_captured), 
                        UVM_MEDIUM)
                    matches++;
                end
                else begin
                    `uvm_error("SPI_SCOREBOARD", 
                        $sformatf("FAIL: Expected MOSI=0x%0h, got 0x%0h | Expected MISO=0x%0h, got 0x%0h",
                                  expected_mosi, txn.mosi_captured,
                                  expected_miso, txn.miso_captured))
                    mismatches++;
                end
            end
        endtask
        
        function void set_expected_data(bit [DATA_WIDTH-1:0] mosi, bit [DATA_WIDTH-1:0] miso);
            expected_mosi = mosi;
            expected_miso = miso;
        endfunction
        
        function void report_phase(uvm_phase phase);
            super.report_phase(phase);
            `uvm_info("SPI_SCOREBOARD", 
                $sformatf("Matches: %0d, Mismatches: %0d", matches, mismatches), 
                UVM_LOW)
        endfunction
        
    endclass
    
    // =====================================================================
    // SPI Agent
    // =====================================================================
    class spi_agent extends uvm_agent;
        
        spi_driver driver;
        spi_monitor monitor;
        uvm_sequencer #(spi_transaction) sequencer;
        
        `uvm_component_utils(spi_agent)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            
            monitor = spi_monitor::type_id::create("monitor", this);
            
            if (get_is_active() == UVM_ACTIVE) begin
                driver = spi_driver::type_id::create("driver", this);
                sequencer = uvm_sequencer#(spi_transaction)::type_id::create("sequencer", this);
            end
        endfunction
        
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            
            if (get_is_active() == UVM_ACTIVE) begin
                driver.seq_item_port.connect(sequencer.seq_item_export);
            end
        endfunction
        
    endclass
    
    // =====================================================================
    // SPI Environment
    // =====================================================================
    class spi_env extends uvm_env;
        
        spi_agent agent;
        spi_scoreboard scoreboard;
        
        `uvm_component_utils(spi_env)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            
            agent = spi_agent::type_id::create("agent", this);
            scoreboard = spi_scoreboard::type_id::create("scoreboard", this);
        endfunction
        
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            
            // Connect monitor to scoreboard
            agent.monitor.ap.connect(scoreboard.monitor_fifo.analysis_export);
        endfunction
        
    endclass
    
    // =====================================================================
    // Base Test
    // =====================================================================
    class spi_base_test extends uvm_test;
        
        spi_env env;
        
        `uvm_component_utils(spi_base_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = spi_env::type_id::create("env", this);
        endfunction
        
        function void end_of_elaboration_phase(uvm_phase phase);
            super.end_of_elaboration_phase(phase);
            uvm_top.print_topology();
        endfunction
        
    endclass
    
endpackage

`endif
