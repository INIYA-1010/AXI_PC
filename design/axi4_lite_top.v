//==============================================================================
// File Name    : axi4_lite_top.v
// Block Name   : axi4_lite_top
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

module axi4_lite_top #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter SYS_CLK_FREQ = 50_000_000
)(
    input wire ACLK,
    input wire ARESETn,

    input wire start,
    input wire write,
    input wire [ADDR_WIDTH-1:0] addr,
    input wire [DATA_WIDTH-1:0] wr_data,

    output wire [DATA_WIDTH-1:0] rd_data,
    output wire done,

    inout wire sda,
    inout wire scl
);


wire AWVALID;
wire [ADDR_WIDTH-1:0] AWADDR;
wire [2:0] AWPROT;
wire [1:0] AWBURST;
wire AWREADY;

wire WVALID;
wire [DATA_WIDTH-1:0] WDATA;
wire [(DATA_WIDTH/8)-1:0] WSTRB;
wire WREADY;

wire BVALID;
wire [1:0] BRESP;
wire BREADY;

wire ARVALID;
wire [ADDR_WIDTH-1:0] ARADDR;
wire [2:0] ARPROT;
wire [1:0] ARBURST;
wire ARREADY;

wire [DATA_WIDTH-1:0] RDATA;
wire [1:0] RRESP;
wire RVALID;
wire RREADY;


wire i2c_start;
wire i2c_stop;
wire i2c_wr;

wire [6:0] i2c_addr;

wire [7:0] i2c_tx_data;
wire [7:0] i2c_rx_data;

wire i2c_done;
wire i2c_ack;



axi4_lite_master #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
)
u_axi_master
(
    .ACLK(ACLK),
    .ARESETn(ARESETn),

    .start(start),
    .write(write),
    .addr(addr),
    .wr_data(wr_data),

    .rd_data(rd_data),
    .done(done),

    .AWVALID(AWVALID),
    .AWADDR(AWADDR),
    .AWPROT(AWPROT),
    .AWBURST(AWBURST),
    .AWREADY(AWREADY),

    .WVALID(WVALID),
    .WDATA(WDATA),
    .WSTRB(WSTRB),
    .WREADY(WREADY),

    .BVALID(BVALID),
    .BRESP(BRESP),
    .BREADY(BREADY),

    .ARVALID(ARVALID),
    .ARADDR(ARADDR),
    .ARPROT(ARPROT),
    .ARBURST(ARBURST),
    .ARREADY(ARREADY),

    .RDATA(RDATA),
    .RRESP(RRESP),
    .RVALID(RVALID),
    .RREADY(RREADY)
);



axi4_lite_slave
#(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
)
u_axi_slave
(
    .ACLK(ACLK),
    .ARESETn(ARESETn),

    .AWVALID(AWVALID),
    .AWADDR(AWADDR),
    .AWPROT(AWPROT),
    .AWBURST(AWBURST),
    .AWREADY(AWREADY),

    .WVALID(WVALID),
    .WDATA(WDATA),
    .WSTRB(WSTRB),
    .WREADY(WREADY),

    .BVALID(BVALID),
    .BRESP(BRESP),
    .BREADY(BREADY),

    .ARVALID(ARVALID),
    .ARADDR(ARADDR),
    .ARPROT(ARPROT),
    .ARBURST(ARBURST),
    .ARREADY(ARREADY),

    .RDATA(RDATA),
    .RRESP(RRESP),
    .RVALID(RVALID),
    .RREADY(RREADY),

    .start(i2c_start),
    .stop(i2c_stop),
    .wr(i2c_wr),

    .addr(i2c_addr),

    .tx_data(i2c_tx_data),

    .rx_data(i2c_rx_data),
    .transfer_done(i2c_done),
    .ACK(i2c_ack)
);



i2c_master
#(
    .ADDR_WIDTH(7),
    .DATA_WIDTH(8),
    .SYS_CLK_FREQ(SYS_CLK_FREQ),
    .I2C_BUS_FREQ(100_000)
)
u_i2c_master
(
    .clk(ACLK),
    .rst_n(ARESETn),

    .start(i2c_start),
    .stop(i2c_stop),

    .addr(i2c_addr),
    .wr(i2c_wr),

    .in_data(i2c_tx_data),
    .out_data(i2c_rx_data),

    .done(i2c_done),
    .ACK(i2c_ack),

    .sda(sda),
    .scl(scl)
);


endmodule
