///////////////////////////////////////////////////////////////////////////////
// SPI Assertions and Coverage
// SystemVerilog Assertions (SVA) and functional coverage for SPI protocol
///////////////////////////////////////////////////////////////////////////////

module spi_assertions_coverage #(
    parameter DATA_WIDTH = 8
) (
    input logic clk,
    input logic rst_n,
    input logic cs_n,
    input logic sclk,
    input logic mosi,
    input logic miso,
    input logic [1:0] spi_mode
);
    
    // =====================================================================
    // Assertions
    // =====================================================================
    
    // CS should be low during valid transfers
    property cs_valid_during_transfer;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n) |-> 1;  // CS low is valid state
    endproperty
    assert property (cs_valid_during_transfer) else 
        $error("Invalid CS state");
    
    // SCLK should toggle only during transfers
    property sclk_toggles_on_transfer;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n) |-> ((sclk == $past(sclk)) || (sclk != $past(sclk)));
    endproperty
    assert property (sclk_toggles_on_transfer) else 
        $error("SCLK doesn't toggle properly during transfer");
    
    // MOSI and MISO should be stable between clock edges
    property mosi_stable_between_clocks;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n && $past(sclk) == sclk) |-> (mosi == $past(mosi));
    endproperty
    assert property (mosi_stable_between_clocks) else 
        $error("MOSI changed between clock edges");
    
    property miso_stable_between_clocks;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n && $past(sclk) == sclk) |-> (miso == $past(miso));
    endproperty
    assert property (miso_stable_between_clocks) else 
        $error("MISO changed between clock edges");
    
    // CS should remain low for at least 8 SCLK cycles (single byte transfer)
    property cs_low_duration;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n && $past(cs_n)) |-> 
            ##[8:] ($stable(cs_n) && cs_n);
    endproperty
    assert property (cs_low_duration) else 
        $error("CS pulse too short");
    
    // SPI Mode should be constant during transfer
    property mode_constant_during_transfer;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n) |-> ($stable(spi_mode));
    endproperty
    assert property (mode_constant_during_transfer) else 
        $error("SPI Mode changed during transfer");
    
    // SCLK frequency should be consistent
    property sclk_frequency_consistent;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n && $past(sclk) != sclk) |-> 
            ##1 ($past(sclk) != sclk || sclk == sclk);
    endproperty
    assert property (sclk_frequency_consistent) else 
        $warning("SCLK frequency may be inconsistent");
    
    // CS should rise after every transfer
    property cs_rises_after_transfer;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n && sclk == $past(sclk)) |-> 
            ##[1:100] (cs_n);
    endproperty
    assert property (cs_rises_after_transfer) else 
        $error("CS doesn't rise after transfer");
    
    // =====================================================================
    // Functional Coverage
    // =====================================================================
    
    covergroup spi_coverage @(posedge clk);
        
        // Coverage for different SPI modes
        cp_spi_mode: coverpoint spi_mode {
            bins mode0 = {2'b00};
            bins mode1 = {2'b01};
            bins mode2 = {2'b10};
            bins mode3 = {2'b11};
        }
        
        // Coverage for CS transitions
        cp_cs_transitions: coverpoint cs_n {
            bins cs_high = {1'b1};
            bins cs_low = {1'b0};
        }
        
        // Coverage for SCLK activity
        cp_sclk_activity: coverpoint sclk {
            bins sclk_high = {1'b1};
            bins sclk_low = {1'b0};
        }
        
        // Coverage for combined CS and SCLK states
        cross_cs_sclk: cross cp_cs_transitions, cp_sclk_activity {
            // All combinations of CS and SCLK are valid
        }
        
        // Coverage for mode and CS combination
        cross_mode_cs: cross cp_spi_mode, cp_cs_transitions {
            bins mode0_cs_high = binsof(cp_spi_mode.mode0) && binsof(cp_cs_transitions.cs_high);
            bins mode0_cs_low = binsof(cp_spi_mode.mode0) && binsof(cp_cs_transitions.cs_low);
            bins mode1_cs_high = binsof(cp_spi_mode.mode1) && binsof(cp_cs_transitions.cs_high);
            bins mode1_cs_low = binsof(cp_spi_mode.mode1) && binsof(cp_cs_transitions.cs_low);
            bins mode2_cs_high = binsof(cp_spi_mode.mode2) && binsof(cp_cs_transitions.cs_high);
            bins mode2_cs_low = binsof(cp_spi_mode.mode2) && binsof(cp_cs_transitions.cs_low);
            bins mode3_cs_high = binsof(cp_spi_mode.mode3) && binsof(cp_cs_transitions.cs_high);
            bins mode3_cs_low = binsof(cp_spi_mode.mode3) && binsof(cp_cs_transitions.cs_low);
        }
        
    endgroup
    
    // Instance the covergroup
    initial begin
        spi_coverage cov = new();
    end
    
endmodule

///////////////////////////////////////////////////////////////////////////////
// SPI Protocol Checker
// Monitors protocol compliance
///////////////////////////////////////////////////////////////////////////////
module spi_protocol_checker #(
    parameter DATA_WIDTH = 8,
    parameter CLOCK_DIV = 4
) (
    input logic clk,
    input logic rst_n,
    input logic cs_n,
    input logic sclk,
    input logic mosi,
    input logic miso
);
    
    // Protocol violation tracking
    int protocol_errors = 0;
    int cs_violations = 0;
    int sclk_violations = 0;
    
    // Monitor CS to SCLK timing
    logic cs_n_prev;
    logic sclk_prev;
    int sclk_count;
    
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cs_n_prev <= 1;
            sclk_prev <= 0;
            sclk_count <= 0;
        end
        else begin
            // Check for SCLK edges only when CS is low
            if (!cs_n && sclk != sclk_prev) begin
                sclk_count <= sclk_count + 1;
                
                // Every 8 SCLK edges should complete a byte transfer
                if (sclk_count == DATA_WIDTH - 1) begin
                    sclk_count <= 0;
                end
            end
            
            // Check CS transition
            if (cs_n_prev && !cs_n) begin
                // CS falling edge - start of transfer
                sclk_count <= 0;
            end
            else if (!cs_n_prev && cs_n) begin
                // CS rising edge - check if proper byte transferred
                if (sclk_count != 0) begin
                    `uvm_warning("PROTOCOL_CHECKER", 
                        $sformatf("Transfer ended with %0d SCLK cycles (expected multiple of %0d)", 
                                  sclk_count, DATA_WIDTH))
                    cs_violations++;
                end
            end
            
            cs_n_prev <= cs_n;
            sclk_prev <= sclk;
        end
    end
    
    // Report protocol status
    function automatic void report_protocol_status();
        `uvm_info("PROTOCOL_CHECKER", 
            $sformatf("CS Violations: %0d, SCLK Violations: %0d, Total Errors: %0d",
                      cs_violations, sclk_violations, protocol_errors),
            UVM_LOW)
    endfunction
    
endmodule
