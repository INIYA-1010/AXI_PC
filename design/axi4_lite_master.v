//==============================================================================
// File Name    : axi4_lite_master.v
// Block Name   : axi4_lite_master
// Project      : AXI_PC
// Project Root : /home/nova/Projects/AXI_PC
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
// Created On   : 14-Jul-2026
//==============================================================================
// Revision History
//------------------------------------------------------------------------------
// Version | Date        | Author     | Description
//------------------------------------------------------------------------------
// 1.0     | 14-Jul-2026 | INIYAVAN | Initial implementation
//==============================================================================

//==============================================================================
// File Name    : axi4_lite_master.v
// Description  : AXI4-Lite Master Interface for SPI Controller
//==============================================================================

module axi4_lite_master #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input  wire                     ACLK,
    input  wire                     ARESETn,

    // User Interface
    input  wire                     start,
    input  wire                     write,
    input  wire [ADDR_WIDTH-1:0]    addr,
    input  wire [DATA_WIDTH-1:0]    wr_data,

    output reg  [DATA_WIDTH-1:0]    rd_data,
    output reg                      done,

    // AXI Write Address Channel
    output reg                      AWVALID,
    output reg [ADDR_WIDTH-1:0]     AWADDR,
    output reg [2:0]                AWPROT,
    output reg [1:0]                AWBURST,
    input  wire                     AWREADY,

    // AXI Write Data Channel
    output reg                      WVALID,
    output reg [DATA_WIDTH-1:0]     WDATA,
    output reg [(DATA_WIDTH/8)-1:0] WSTRB,
    input  wire                     WREADY,

    // AXI Write Response Channel
    input  wire                     BVALID,
    input  wire [1:0]               BRESP,
    output reg                      BREADY,

    // AXI Read Address Channel
    output reg                      ARVALID,
    output reg [ADDR_WIDTH-1:0]     ARADDR,
    output reg [2:0]                ARPROT,
    output reg [1:0]                ARBURST,
    input  wire                     ARREADY,

    // AXI Read Data Channel
    input  wire [DATA_WIDTH-1:0]    RDATA,
    input  wire [1:0]               RRESP,
    input  wire                     RVALID,
    output reg                      RREADY
);

localparam IDLE      = 3'd0;
localparam WR_ADDR   = 3'd1;
localparam WR_DATA   = 3'd2;
localparam WR_RESP   = 3'd3;
localparam RD_ADDR   = 3'd4;
localparam RD_DATA   = 3'd5;
localparam DONE      = 3'd6;

reg [2:0] state;

always @(posedge ACLK or negedge ARESETn)
begin
    if(!ARESETn)
    begin
        state <= IDLE;

        AWVALID <= 1'b0;
        AWADDR  <= {ADDR_WIDTH{1'b0}};
        AWPROT  <= 3'b000;
        AWBURST <= 2'b00;

        WVALID <= 1'b0;
        WDATA  <= {DATA_WIDTH{1'b0}};
        WSTRB  <= {(DATA_WIDTH/8){1'b0}};

        BREADY <= 1'b0;

        ARVALID <= 1'b0;
        ARADDR  <= {ADDR_WIDTH{1'b0}};
        ARPROT  <= 3'b000;
        ARBURST <= 2'b00;

        RREADY  <= 1'b0;

        rd_data <= {DATA_WIDTH{1'b0}};
        done    <= 1'b0;
    end
end

    always @(*)
    begin
        case(state)
        IDLE:
        begin
            done <= 1'b0;
            AWVALID <= 1'b0;
            WVALID  <= 1'b0;
            BREADY  <= 1'b0;
            ARVALID <= 1'b0;
            RREADY  <= 1'b0;
            if(start)
            begin
                if(write)
                    state <= WR_ADDR;
                else
                    state <= RD_ADDR;
            end
        end

        WR_ADDR:
        begin
            AWADDR  <= addr;
            AWVALID <= 1'b1;
            AWPROT  <= 3'b000;
            AWBURST <= 2'b00;
            if(AWVALID && AWREADY)
            begin
                AWVALID <= 1'b0;
                state   <= WR_DATA;
            end
        end

        WR_DATA:
        begin
            WVALID <= 1'b1;
            WDATA  <= wr_data;
            WSTRB  <= {(DATA_WIDTH/8){1'b1}};
            if(WVALID && WREADY)
            begin
                WVALID <= 1'b0;
            WSTRB  <= {(DATA_WIDTH/8){1'b0}};
                state  <= WR_RESP;
            end
        end

	WR_RESP:
	begin
	    if(!BREADY)
	        BREADY <= 1'b1;

	    else if(BVALID && BREADY)
	    begin
	        BREADY <= 1'b0;
	        state  <= DONE;
	    end
	end

        RD_ADDR:
        begin
            ARADDR  <= addr;
            ARVALID <= 1'b1;
            ARPROT  <= 3'b000;
            ARBURST <= 2'b00;
            if(ARVALID && ARREADY)
            begin
                ARVALID <= 1'b0;
                state   <= RD_DATA;
            end
        end

	RD_DATA:
	begin
	    if(!RREADY)
	        RREADY <= 1'b1;

	    else if(RVALID && RREADY)
	    begin
	        rd_data <= RDATA;
	        RREADY  <= 1'b0;
	        state   <= DONE;
	    end
	end

        DONE:
        begin
            done <= 1'b1;
            state <= IDLE;
        end

        default:
            state <= IDLE;
        endcase
    end

endmodule
