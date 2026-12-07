//==============================================================================
// File Name    : axi4_lite_slave.v
// Block Name   : axi4_lite_slave
// Project      : I2C
// Project Root : /home/nova/Projects/I2C
// Language     : Verilog HDL
//==============================================================================
//
// Description  :
//
//
// Dependencies :
//   None
//
// Author       : INIYAVAN
// Created On   : 21-Jul-2026
//==============================================================================
// Revision History
//------------------------------------------------------------------------------
// Version | Date        | Author     | Description
//------------------------------------------------------------------------------
// 1.0     | 21-Jul-2026 | INIYAVAN | Initial implementation
//==============================================================================

module axi4_lite_slave #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input wire ACLK,
    input wire ARESETn,

    input wire AWVALID,
    input wire [ADDR_WIDTH-1:0] AWADDR,
    input wire [2:0] AWPROT,
    input wire [1:0] AWBURST,
    output reg AWREADY,

    input wire WVALID,
    input wire [DATA_WIDTH-1:0] WDATA,
    input wire [(DATA_WIDTH/8)-1:0] WSTRB,
    output reg WREADY,

    output reg BVALID,
    output reg [1:0] BRESP,
    input wire BREADY,

    input wire ARVALID,
    input wire [ADDR_WIDTH-1:0] ARADDR,
    input wire [2:0] ARPROT,
    input wire [1:0] ARBURST,
    output reg ARREADY,

    output reg [DATA_WIDTH-1:0] RDATA,
    output reg [1:0] RRESP,
    output reg RVALID,
    input wire RREADY,

    output reg start,
    output reg stop,
    output reg wr,
    output reg [6:0] addr,
    output reg [7:0] tx_data,

    input wire [7:0] rx_data,
    input wire transfer_done,
    input wire ACK
);


reg [DATA_WIDTH-1:0] control_reg;
reg [DATA_WIDTH-1:0] status_reg;
reg [DATA_WIDTH-1:0] tx_reg;
reg [DATA_WIDTH-1:0] rx_reg;
reg [DATA_WIDTH-1:0] addr_reg;


localparam CONTROL_ADDR = 32'h00;
localparam STATUS_ADDR  = 32'h04;
localparam TXDATA_ADDR  = 32'h08;
localparam RXDATA_ADDR  = 32'h0C;
localparam ADDR_ADDR    = 32'h10;


always @(posedge ACLK or negedge ARESETn)
begin
    if(!ARESETn)
    begin
        AWREADY <= 1'b0;
        WREADY  <= 1'b0;
        start   <= 1'b0;
        BVALID  <= 1'b0;
        BRESP   <= 2'b00;

        control_reg <= 32'd0;
        status_reg  <= 32'd0;
        tx_reg      <= 32'd0;
        rx_reg      <= 32'd0;
        addr_reg    <= 32'd0;

        start   <= 1'b0;
        stop    <= 1'b0;
        wr      <= 1'b0;
        addr    <= 7'd0;
        tx_data <= 8'd0;
    end
    else
    begin
        AWREADY <= 1'b0;
        WREADY  <= 1'b0;
        start   <= 1'b0;

        if(AWVALID && !AWREADY)
        begin
            AWREADY <= 1'b1;
        end

        if(WVALID && !WREADY)
        begin
            WREADY <= 1'b1;

            start <= 1'b0;

            case(AWADDR)

            CONTROL_ADDR:
            begin
                control_reg <= WDATA;
                start <= WDATA[0];
                stop  <= WDATA[1];
                wr    <= WDATA[2];
            end

            TXDATA_ADDR:
            begin
                tx_reg <= WDATA;
                tx_data <= WDATA[7:0];
            end

            ADDR_ADDR:
            begin
                addr_reg <= WDATA;
                addr <= WDATA[6:0];
            end

            default:
            begin
            end

            endcase

            BVALID <= 1'b1;
            BRESP <= 2'b00;
        end


        if(BVALID && BREADY)
        begin
            BVALID <= 1'b0;
        end


        if(transfer_done)
        begin
            status_reg[0] <= 1'b1;
            status_reg[1] <= ACK;
            rx_reg[7:0] <= rx_data;
        end
        else
        begin
            status_reg[0] <= 1'b0;
        end

    end
end


always @(posedge ACLK or negedge ARESETn)
begin
    if(!ARESETn)
    begin
        ARREADY <= 1'b0;
        RVALID  <= 1'b0;
        RRESP   <= 2'b00;
        RDATA   <= 32'd0;
    end
    else
    begin

        if(ARVALID && !ARREADY && !RVALID)
        begin
            ARREADY <= 1'b1;

            case(ARADDR)

            CONTROL_ADDR:
                RDATA <= control_reg;

            STATUS_ADDR:
                RDATA <= status_reg;

            TXDATA_ADDR:
                RDATA <= tx_reg;

            RXDATA_ADDR:
                RDATA <= rx_reg;

            ADDR_ADDR:
                RDATA <= addr_reg;

            default:
                RDATA <= 32'h00000000;

            endcase

            RVALID <= 1'b1;
            RRESP <= 2'b00;
        end
        else if(ARREADY)
        begin
            ARREADY <= 1'b0;
        end


        if(RVALID && RREADY)
        begin
            RVALID <= 1'b0;
        end

    end
end

endmodule
