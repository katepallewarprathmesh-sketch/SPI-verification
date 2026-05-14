///////////////////////////////////////////////////////////////////////////////
// SPI Master Module
// Supports SPI Mode 0-3, configurable data width and clock frequency
// Modes: 0=(CPOL=0,CPHA=0), 1=(CPOL=0,CPHA=1), 2=(CPOL=1,CPHA=0), 3=(CPOL=1,CPHA=1)
///////////////////////////////////////////////////////////////////////////////

module spi_master #(
    parameter DATA_WIDTH  = 8,
    parameter CLOCK_DIV   = 4,    // Clock divider: spi_clk = clk / (2*CLOCK_DIV)
    parameter MODE        = 0,    // SPI Mode 0-3
    parameter LSB_FIRST   = 0     // 0 = MSB first, 1 = LSB first
) (
    input  logic                    clk,
    input  logic                    rst_n,
    
    // Control interface
    input  logic                    start_transfer,
    input  logic [DATA_WIDTH-1:0]   data_out,
    output logic [DATA_WIDTH-1:0]   data_in,
    output logic                    transfer_done,
    
    // SPI Interface
    spi_interface.master            spi
);

    // Extract CPOL and CPHA from MODE
    localparam CPOL = MODE[1];
    localparam CPHA = MODE[0];
    
    // Internal signals
    logic [DATA_WIDTH-1:0]          tx_data;
    logic [DATA_WIDTH-1:0]          rx_data;
    logic [$clog2(DATA_WIDTH)-1:0]  bit_counter;
    logic [$clog2(CLOCK_DIV*2):0]   clock_counter;
    logic                           sclk_internal;
    logic                           transfer_active;
    logic                           sclk_edge;
    logic                           sclk_sample_edge;
    
    // Generate internal SPI clock
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            clock_counter <= 0;
            sclk_internal <= CPOL;
        end
        else if (!transfer_active) begin
            clock_counter <= 0;
            sclk_internal <= CPOL;
        end
        else begin
            if (clock_counter == CLOCK_DIV - 1) begin
                clock_counter <= 0;
                sclk_internal <= ~sclk_internal;
            end
            else begin
                clock_counter <= clock_counter + 1;
            end
        end
    end
    
    // Edge detection for SPI clock
    logic sclk_internal_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sclk_internal_r <= CPOL;
        else
            sclk_internal_r <= sclk_internal;
    end
    
    assign sclk_edge = sclk_internal != sclk_internal_r;
    
    // Determine sampling and shifting edges
    generate
        if (CPHA == 0) begin
            // Sample on leading edge, shift on trailing edge
            assign sclk_sample_edge = (CPOL == 0) ? (sclk_internal && !sclk_internal_r) :
                                                     (!sclk_internal && sclk_internal_r);
        end
        else begin
            // Shift on leading edge, sample on trailing edge
            assign sclk_sample_edge = (CPOL == 0) ? (!sclk_internal && sclk_internal_r) :
                                                     (sclk_internal && !sclk_internal_r);
        end
    endgenerate
    
    // Transfer control
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            transfer_active <= 0;
            transfer_done <= 0;
            bit_counter <= 0;
        end
        else begin
            transfer_done <= 0;
            
            if (start_transfer && !transfer_active) begin
                transfer_active <= 1;
                bit_counter <= 0;
                tx_data <= data_out;
            end
            else if (transfer_active && sclk_edge) begin
                bit_counter <= bit_counter + 1;
                
                if (bit_counter == DATA_WIDTH - 1) begin
                    transfer_active <= 0;
                    transfer_done <= 1;
                end
            end
        end
    end
    
    // Shift register for transmit
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            tx_data <= 0;
        else if (start_transfer && !transfer_active)
            tx_data <= data_out;
        else if (transfer_active && sclk_edge) begin
            if (LSB_FIRST)
                tx_data <= tx_data >> 1;
            else
                tx_data <= tx_data << 1;
        end
    end
    
    // Shift register for receive
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rx_data <= 0;
        else if (start_transfer && !transfer_active)
            rx_data <= 0;
        else if (transfer_active && sclk_sample_edge) begin
            if (LSB_FIRST)
                rx_data <= {spi.miso, rx_data[DATA_WIDTH-1:1]};
            else
                rx_data <= {rx_data[DATA_WIDTH-2:0], spi.miso};
        end
    end
    
    // Assign SPI outputs
    assign spi.sclk = sclk_internal;
    assign spi.cs_n = ~transfer_active;
    assign spi.mosi = LSB_FIRST ? tx_data[0] : tx_data[DATA_WIDTH-1];
    assign data_in = rx_data;
    
endmodule
