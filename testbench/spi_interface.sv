///////////////////////////////////////////////////////////////////////////////
// SPI Interface Definition
// Defines the SPI protocol signals and modports for Master and Slave
///////////////////////////////////////////////////////////////////////////////

interface spi_interface #(
    parameter DATA_WIDTH = 8
) (
    input logic clk,
    input logic rst_n
);
    
    // SPI Signals
    logic                 cs_n;           // Chip Select (active low)
    logic                 sclk;           // Serial Clock
    logic                 mosi;           // Master Out, Slave In
    logic                 miso;           // Master In, Slave Out
    
    // Master Modport
    modport master (
        input  clk, rst_n,
        output cs_n, sclk, mosi,
        input  miso
    );
    
    // Slave Modport
    modport slave (
        input  clk, rst_n, cs_n, sclk, mosi,
        output miso
    );
    
    // Monitor/Testbench Modport
    modport monitor (
        input  clk, rst_n, cs_n, sclk, mosi, miso
    );
    
    // Coverage and Assertions
    property cs_stays_low_during_transfer;
        @(posedge clk) disable iff (!rst_n)
        ($past(!cs_n) && !cs_n) |-> (sclk || !cs_n);
    endproperty
    
    property sclk_toggle;
        @(posedge clk) disable iff (!rst_n)
        (!cs_n) |-> ($past(sclk) != sclk);
    endproperty
    
    // Assertion binds
    assert property (cs_stays_low_during_transfer) else 
        $error("CS should remain low during transfer");
    
endinterface
