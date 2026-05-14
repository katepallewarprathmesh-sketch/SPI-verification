///////////////////////////////////////////////////////////////////////////////
// SPI Slave Module
// Responds to Master requests, supports SPI Modes 0-3
///////////////////////////////////////////////////////////////////////////////

module spi_slave #(
    parameter DATA_WIDTH = 8,
    parameter MODE       = 0,    // SPI Mode 0-3
    parameter LSB_FIRST  = 0     // 0 = MSB first, 1 = LSB first
) (
    input  logic                    clk,
    input  logic                    rst_n,
    
    // Control interface
    input  logic [DATA_WIDTH-1:0]   data_out,
    output logic [DATA_WIDTH-1:0]   data_in,
    output logic                    transfer_done,
    
    // SPI Interface
    spi_interface.slave             spi
);

    // Extract CPOL and CPHA from MODE
    localparam CPOL = MODE[1];
    localparam CPHA = MODE[0];
    
    // Internal signals
    logic [DATA_WIDTH-1:0]          tx_data;
    logic [DATA_WIDTH-1:0]          rx_data;
    logic [$clog2(DATA_WIDTH)-1:0]  bit_counter;
    logic                           transfer_active;
    logic                           transfer_active_r;
    logic                           sclk_r, sclk_r2;
    logic                           mosi_r;
    logic                           sclk_edge;
    logic                           cs_transition;
    
    // Detect CS transition (start of transfer)
    logic cs_n_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            cs_n_r <= 1;
        else
            cs_n_r <= spi.cs_n;
    end
    
    assign cs_transition = cs_n_r && !spi.cs_n;  // Falling edge on CS_N
    
    // Transfer control
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            transfer_active <= 0;
            transfer_active_r <= 0;
            transfer_done <= 0;
            bit_counter <= 0;
            tx_data <= 0;
            rx_data <= 0;
        end
        else begin
            transfer_active_r <= transfer_active;
            transfer_done <= 0;
            
            // Start transfer on CS falling edge
            if (cs_transition) begin
                transfer_active <= 1;
                bit_counter <= 0;
                tx_data <= data_out;
                rx_data <= 0;
            end
            else if (!spi.cs_n) begin
                transfer_active <= 1;
                
                // Detect SCLK edge
                if (sclk_edge) begin
                    bit_counter <= bit_counter + 1;
                    
                    if (bit_counter == DATA_WIDTH - 1) begin
                        transfer_active <= 0;
                    end
                end
            end
            else begin
                transfer_active <= 0;
            end
            
            // Signal transfer completion on CS rising edge
            if (transfer_active_r && spi.cs_n && !cs_n_r)
                transfer_done <= 1;
        end
    end
    
    // Synchronize SCLK and detect edges
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_r <= CPOL;
            sclk_r2 <= CPOL;
            mosi_r <= 0;
        end
        else begin
            sclk_r <= spi.sclk;
            sclk_r2 <= sclk_r;
            mosi_r <= spi.mosi;
        end
    end
    
    assign sclk_edge = sclk_r != sclk_r2;
    
    // Determine sampling and shifting edges based on CPHA
    logic sclk_sample_edge;
    generate
        if (CPHA == 0) begin
            // Sample on leading edge, shift on trailing edge
            assign sclk_sample_edge = (CPOL == 0) ? (sclk_r && !sclk_r2) :
                                                     (!sclk_r && sclk_r2);
        end
        else begin
            // Shift on leading edge, sample on trailing edge
            assign sclk_sample_edge = (CPOL == 0) ? (!sclk_r && sclk_r2) :
                                                     (sclk_r && !sclk_r2);
        end
    endgenerate
    
    // Shift register for receive
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rx_data <= 0;
        else if (cs_transition)
            rx_data <= 0;
        else if (transfer_active && sclk_sample_edge) begin
            if (LSB_FIRST)
                rx_data <= {mosi_r, rx_data[DATA_WIDTH-1:1]};
            else
                rx_data <= {rx_data[DATA_WIDTH-2:0], mosi_r};
        end
    end
    
    // Shift register for transmit
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            tx_data <= 0;
        else if (cs_transition)
            tx_data <= data_out;
        else if (transfer_active && sclk_edge && !(sclk_sample_edge)) begin
            if (LSB_FIRST)
                tx_data <= tx_data >> 1;
            else
                tx_data <= tx_data << 1;
        end
    end
    
    // Assign SPI outputs
    assign spi.miso = LSB_FIRST ? tx_data[0] : tx_data[DATA_WIDTH-1];
    assign data_in = rx_data;
    
endmodule
