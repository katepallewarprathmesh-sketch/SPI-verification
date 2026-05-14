///////////////////////////////////////////////////////////////////////////////
// SPI Test Sequences and Tests
// Contains various test scenarios for SPI protocol verification
///////////////////////////////////////////////////////////////////////////////

`ifndef SPI_TESTS
`define SPI_TESTS

package spi_tests_pkg;
    import uvm_pkg::*;
    import spi_pkg::*;
    
    `include "uvm_macros.svh"
    
    // =====================================================================
    // Base Sequence
    // =====================================================================
    class spi_base_sequence extends uvm_sequence #(spi_transaction);
        
        `uvm_object_utils(spi_base_sequence)
        
        function new(string name = "spi_base_sequence");
            super.new(name);
        endfunction
        
    endclass
    
    // =====================================================================
    // Single Transfer Sequence
    // =====================================================================
    class spi_single_transfer_sequence extends spi_base_sequence;
        
        rand bit [DATA_WIDTH-1:0] mosi_data;
        rand bit [DATA_WIDTH-1:0] miso_data;
        rand bit [1:0] spi_mode;
        
        `uvm_object_utils(spi_single_transfer_sequence)
        
        function new(string name = "spi_single_transfer_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            txn = spi_transaction::type_id::create("txn");
            start_item(txn);
                txn.mosi_data = mosi_data;
                txn.miso_data = miso_data;
                txn.spi_mode = spi_mode;
                txn.lsb_first = 0;
                txn.inter_frame_delay = 10;
            finish_item(txn);
            
            `uvm_info("SPI_SINGLE_TRANSFER", 
                $sformatf("Sent MOSI=0x%0h, Expected MISO=0x%0h, Mode=%0d", 
                          mosi_data, miso_data, spi_mode), 
                UVM_MEDIUM)
        endtask
        
    endclass
    
    // =====================================================================
    // Multiple Transfer Sequence
    // =====================================================================
    class spi_multiple_transfer_sequence extends spi_base_sequence;
        
        rand int num_transfers;
        rand bit [1:0] spi_mode;
        
        constraint valid_transfers {
            num_transfers inside {[1:10]};
        }
        
        `uvm_object_utils(spi_multiple_transfer_sequence)
        
        function new(string name = "spi_multiple_transfer_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            for (int i = 0; i < num_transfers; i++) begin
                txn = spi_transaction::type_id::create($sformatf("txn_%0d", i));
                start_item(txn);
                    txn.randomize();
                    txn.spi_mode = spi_mode;
                finish_item(txn);
                
                `uvm_info("SPI_MULTI_TRANSFER", 
                    $sformatf("Transfer %0d: MOSI=0x%0h, Mode=%0d", 
                              i, txn.mosi_data, spi_mode), 
                    UVM_MEDIUM)
            end
        endtask
        
    endclass
    
    // =====================================================================
    // All Modes Test Sequence
    // =====================================================================
    class spi_all_modes_sequence extends spi_base_sequence;
        
        rand bit [DATA_WIDTH-1:0] test_data;
        
        `uvm_object_utils(spi_all_modes_sequence)
        
        function new(string name = "spi_all_modes_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            for (int mode = 0; mode < 4; mode++) begin
                txn = spi_transaction::type_id::create($sformatf("txn_mode_%0d", mode));
                start_item(txn);
                    txn.mosi_data = test_data;
                    txn.miso_data = test_data;
                    txn.spi_mode = mode;
                    txn.lsb_first = 0;
                finish_item(txn);
                
                `uvm_info("SPI_ALL_MODES", 
                    $sformatf("Testing Mode %0d: Data=0x%0h", mode, test_data), 
                    UVM_MEDIUM)
            end
        endtask
        
    endclass
    
    // =====================================================================
    // LSB First Sequence
    // =====================================================================
    class spi_lsb_first_sequence extends spi_base_sequence;
        
        rand bit [DATA_WIDTH-1:0] data;
        
        `uvm_object_utils(spi_lsb_first_sequence)
        
        function new(string name = "spi_lsb_first_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            txn = spi_transaction::type_id::create("txn");
            start_item(txn);
                txn.mosi_data = data;
                txn.miso_data = data;
                txn.spi_mode = 0;
                txn.lsb_first = 1;
            finish_item(txn);
            
            `uvm_info("SPI_LSB_FIRST", 
                $sformatf("LSB First transfer: Data=0x%0h", data), 
                UVM_MEDIUM)
        endtask
        
    endclass
    
    // =====================================================================
    // Random Data Sequence
    // =====================================================================
    class spi_random_data_sequence extends spi_base_sequence;
        
        rand int num_transfers;
        
        constraint valid_transfers {
            num_transfers inside {[5:20]};
        }
        
        `uvm_object_utils(spi_random_data_sequence)
        
        function new(string name = "spi_random_data_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            for (int i = 0; i < num_transfers; i++) begin
                txn = spi_transaction::type_id::create($sformatf("txn_%0d", i));
                start_item(txn);
                    assert(txn.randomize());
                finish_item(txn);
            end
        endtask
        
    endclass
    
    // =====================================================================
    // Edge Cases Sequence
    // =====================================================================
    class spi_edge_cases_sequence extends spi_base_sequence;
        
        `uvm_object_utils(spi_edge_cases_sequence)
        
        function new(string name = "spi_edge_cases_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            // Test all zeros
            txn = spi_transaction::type_id::create("txn_zeros");
            start_item(txn);
                txn.mosi_data = 8'b0000_0000;
                txn.miso_data = 8'b0000_0000;
                txn.spi_mode = 0;
            finish_item(txn);
            
            // Test all ones
            txn = spi_transaction::type_id::create("txn_ones");
            start_item(txn);
                txn.mosi_data = 8'b1111_1111;
                txn.miso_data = 8'b1111_1111;
                txn.spi_mode = 0;
            finish_item(txn);
            
            // Test alternating pattern
            txn = spi_transaction::type_id::create("txn_alternating");
            start_item(txn);
                txn.mosi_data = 8'b1010_1010;
                txn.miso_data = 8'b0101_0101;
                txn.spi_mode = 0;
            finish_item(txn);
            
            `uvm_info("SPI_EDGE_CASES", "Completed edge case testing", UVM_MEDIUM)
        endtask
        
    endclass
    
    // =====================================================================
    // Stress Test Sequence
    // =====================================================================
    class spi_stress_sequence extends spi_base_sequence;
        
        `uvm_object_utils(spi_stress_sequence)
        
        function new(string name = "spi_stress_sequence");
            super.new(name);
        endfunction
        
        task body();
            spi_transaction txn;
            
            for (int i = 0; i < 100; i++) begin
                txn = spi_transaction::type_id::create($sformatf("txn_%0d", i));
                start_item(txn);
                    assert(txn.randomize());
                    txn.inter_frame_delay = 0;  // Minimal delay for stress
                finish_item(txn);
            end
            
            `uvm_info("SPI_STRESS", "Completed 100 stress transfers", UVM_MEDIUM)
        endtask
        
    endclass
    
    // =====================================================================
    // Test Cases
    // =====================================================================
    
    // Basic functionality test
    class spi_basic_test extends spi_base_test;
        
        `uvm_component_utils(spi_basic_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_single_transfer_sequence seq;
            
            phase.raise_objection(this);
            
            seq = spi_single_transfer_sequence::type_id::create("seq");
            seq.mosi_data = 8'hA5;
            seq.miso_data = 8'h5A;
            seq.spi_mode = 0;
            seq.start(env.agent.sequencer);
            
            #1000;
            phase.drop_objection(this);
        endtask
        
    endclass
    
    // Multiple transfers test
    class spi_multiple_test extends spi_base_test;
        
        `uvm_component_utils(spi_multiple_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_multiple_transfer_sequence seq;
            
            phase.raise_objection(this);
            
            seq = spi_multiple_transfer_sequence::type_id::create("seq");
            seq.num_transfers = 5;
            seq.spi_mode = 0;
            seq.start(env.agent.sequencer);
            
            #2000;
            phase.drop_objection(this);
        endtask
        
    endclass
    
    // All modes test
    class spi_modes_test extends spi_base_test;
        
        `uvm_component_utils(spi_modes_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_all_modes_sequence seq;
            
            phase.raise_objection(this);
            
            seq = spi_all_modes_sequence::type_id::create("seq");
            seq.test_data = 8'hCC;
            seq.start(env.agent.sequencer);
            
            #3000;
            phase.drop_objection(this);
        endtask
        
    endclass
    
    // Edge cases test
    class spi_edge_cases_test extends spi_base_test;
        
        `uvm_component_utils(spi_edge_cases_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_edge_cases_sequence seq;
            
            phase.raise_objection(this);
            
            seq = spi_edge_cases_sequence::type_id::create("seq");
            seq.start(env.agent.sequencer);
            
            #2000;
            phase.drop_objection(this);
        endtask
        
    endclass
    
    // Random stress test
    class spi_stress_test extends spi_base_test;
        
        `uvm_component_utils(spi_stress_test)
        
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        
        task run_phase(uvm_phase phase);
            spi_stress_sequence seq;
            
            phase.raise_objection(this);
            
            seq = spi_stress_sequence::type_id::create("seq");
            seq.start(env.agent.sequencer);
            
            #10000;
            phase.drop_objection(this);
        endtask
        
    endclass
    
endpackage

`endif
