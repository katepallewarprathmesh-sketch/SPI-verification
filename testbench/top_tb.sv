///////////////////////////////////////////////////////////////////////////////
// SPI Verification Testbench
// Top-level testbench for SPI protocol verification
///////////////////////////////////////////////////////////////////////////////

`timescale 1ns/1ps

module top_tb;
    
    import uvm_pkg::*;
    import spi_pkg::*;
    import spi_tests_pkg::*;
    
    `include "uvm_macros.svh"
    
    // =====================================================================
    // Testbench Parameters
    // =====================================================================
    parameter CLOCK_PERIOD = 10;   // 100MHz clock
    parameter DATA_WIDTH = 8;
    parameter CLOCK_DIV = 4;       // SPI clock = system clock / (2*CLOCK_DIV)
    
    // =====================================================================
    // Testbench Signals
    // =====================================================================
    logic clk;
    logic rst_n;
    
    // =====================================================================
    // Interface Instantiation
    // =====================================================================
    spi_interface #(.DATA_WIDTH(DATA_WIDTH)) spi_if (
        .clk(clk),
        .rst_n(rst_n)
    );
    
    // =====================================================================
    // DUT Instantiation
    // =====================================================================
    
    // SPI Master
    spi_master #(
        .DATA_WIDTH(DATA_WIDTH),
        .CLOCK_DIV(CLOCK_DIV),
        .MODE(0),
        .LSB_FIRST(0)
    ) master_inst (
        .clk(clk),
        .rst_n(rst_n),
        .start_transfer(1'b0),
        .data_out(8'h00),
        .data_in(),
        .transfer_done(),
        .spi(spi_if.master)
    );
    
    // SPI Slave
    spi_slave #(
        .DATA_WIDTH(DATA_WIDTH),
        .MODE(0),
        .LSB_FIRST(0)
    ) slave_inst (
        .clk(clk),
        .rst_n(rst_n),
        .data_out(8'h00),
        .data_in(),
        .transfer_done(),
        .spi(spi_if.slave)
    );
    
    // =====================================================================
    // SVA and Coverage Binding
    // =====================================================================
    spi_assertions_coverage #(.DATA_WIDTH(DATA_WIDTH)) assertions_inst (
        .clk(clk),
        .rst_n(rst_n),
        .cs_n(spi_if.cs_n),
        .sclk(spi_if.sclk),
        .mosi(spi_if.mosi),
        .miso(spi_if.miso),
        .spi_mode(2'b00)
    );
    
    // Protocol Checker
    spi_protocol_checker #(
        .DATA_WIDTH(DATA_WIDTH),
        .CLOCK_DIV(CLOCK_DIV)
    ) protocol_checker_inst (
        .clk(clk),
        .rst_n(rst_n),
        .cs_n(spi_if.cs_n),
        .sclk(spi_if.sclk),
        .mosi(spi_if.mosi),
        .miso(spi_if.miso)
    );
    
    // =====================================================================
    // Clock Generation
    // =====================================================================
    initial begin
        clk = 0;
        forever #(CLOCK_PERIOD/2) clk = ~clk;
    end
    
    // =====================================================================
    // Reset Generation
    // =====================================================================
    initial begin
        rst_n = 0;
        repeat(10) @(posedge clk);
        rst_n = 1;
    end
    
    // =====================================================================
    // UVM Configuration and Run
    // =====================================================================
    initial begin
        // Set virtual interface in config DB
        uvm_config_db#(virtual spi_interface.master)::set(
            null, "*agent*", "spi_vif", spi_if.master);
        uvm_config_db#(virtual spi_interface.monitor)::set(
            null, "*monitor*", "spi_vif", spi_if.monitor);
        
        // Run the test
        run_test();
    end
    
    // =====================================================================
    // Waveform Dumping (for simulation)
    // =====================================================================
    initial begin
        `ifdef DUMP_WAVES
            $dumpfile("spi_verification.vcd");
            $dumpvars(0, top_tb);
        `endif
    end
    
    // =====================================================================
    // Simulation Timeout
    // =====================================================================
    initial begin
        #1000000;  // 1ms timeout
        `uvm_fatal("TIMEOUT", "Simulation timeout reached")
    end
    
endmodule
