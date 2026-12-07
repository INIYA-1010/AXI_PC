//==============================================================================
// File Name    : tb_axi4_lite_top.v
// Block Name   : tb_axi4_lite_top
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

module tb_axi4_lite_top;

parameter ADDR_WIDTH = 32;
parameter DATA_WIDTH = 32;

reg                     ACLK;
reg                     ARESETn;

reg                     start;
reg                     write;          // AXI write=1 read=0
reg [ADDR_WIDTH-1:0]    addr;
reg [DATA_WIDTH-1:0]    wr_data;

wire [DATA_WIDTH-1:0]   rd_data;
wire                    done;

wire sda;
wire scl;

reg sda_slave_en;
reg sda_slave_out;

reg [3:0] scl_count;

assign sda = sda_slave_en ? sda_slave_out : 1'bz;

pullup(sda);
pullup(scl);

axi4_lite_top
#(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .SYS_CLK_FREQ(50_000_000)
)
dut
(
    .ACLK(ACLK),
    .ARESETn(ARESETn),

    .start(start),
    .write(write),

    .addr(addr),
    .wr_data(wr_data),

    .rd_data(rd_data),
    .done(done),

    .sda(sda),
    .scl(scl)
);

always #10 ACLK = ~ACLK;

initial
begin

    ACLK = 0;
    ARESETn = 0;

    start   = 0;
    write   = 0;
    addr    = 0;
    wr_data = 0;

    sda_slave_en  = 0;
    sda_slave_out = 1;

    #100;
    ARESETn = 1;

    #100;

    //----------------------------------------------------------
    // Example 1 : I2C WRITE
    // AXI write =1
    // I2C rw bit=0
    //----------------------------------------------------------

    axi_write(32'h10,32'h00000050);   // slave address
    axi_write(32'h08,32'h000000A5);   // data

    // Control Register
    // bit0 = start
    // bit1 = rw (0=write,1=read)
    axi_write(32'h00,32'b01);

    wait(done);

    $display("\nI2C WRITE Completed\n");

    #500;

    //----------------------------------------------------------
    // Example 2 : I2C READ
    //----------------------------------------------------------

    axi_write(32'h10,32'h00000050);

    // start=1 rw=1
    axi_write(32'h00,32'b11);

    wait(done);

    $display("\nI2C READ Completed\n");

    //----------------------------------------------------------
    // Read received data register
    //----------------------------------------------------------

    axi_read(32'h0C);

    $display("--------------------------------------");
    $display("Received Data = %h",rd_data);
    $display("--------------------------------------");

    #1000;
    $finish;

end


//------------------------------------------------------
// AXI WRITE TASK
//------------------------------------------------------

task axi_write;

input [31:0] address;
input [31:0] data;

begin

    @(posedge ACLK);

    start   <= 1'b1;
    write   <= 1'b1;          // AXI WRITE

    addr    <= address;
    wr_data <= data;

    @(posedge ACLK);

    start <= 0;

    wait(done);

    @(posedge ACLK);

    write <= 0;

end

endtask


//------------------------------------------------------
// AXI READ TASK
//------------------------------------------------------

task axi_read;

input [31:0] address;

begin

    @(posedge ACLK);

    start <= 1'b1;
    write <= 1'b0;          // AXI READ

    addr  <= address;

    @(posedge ACLK);

    start <= 0;

    wait(done);

    @(posedge ACLK);

    $display("AXI READ Addr=%h Data=%h",address,rd_data);

end

endtask


//------------------------------------------------------
// Simple I2C Slave ACK
//------------------------------------------------------

always @(posedge scl)
begin
    scl_count = scl_count + 1;

    $display("SCL Count = %0d", scl_count);
end

always @(negedge scl)
begin
    if (scl_count == 9)
    begin
        sda_slave_en  <= 1'b1;
        sda_slave_out <= 1'b0;

        $display("TB : ACK Generated");
    end
end

always @(posedge scl)
begin
    if (scl_count == 10)
    begin
        sda_slave_en <= 1'b0;
        scl_count    <= 0;

        $display("TB : ACK Released");
    end
end

always @(sda_slave_en or sda_slave_out)
begin
    $display("TB Slave : %0t en=%b out=%b",
             $time,
             sda_slave_en,
             sda_slave_out);
end

//------------------------------------------------------
// Bus Monitor
//------------------------------------------------------

always @(posedge scl)
begin

    if(ARESETn)
        $display("Time=%0t SDA=%b SCL=%b",$time,sda,scl);

end
always @(sda)
begin
    $display("TB : %0t  SDA changed -> %b", $time, sda);
end

always @(posedge scl)
begin
    $display("TB : %0t  SCL Rising  SDA=%b", $time, sda);
end

always @(negedge scl)
begin
    $display("TB : %0t  SCL Falling SDA=%b", $time, sda);
end

always @(posedge ACLK)
begin
    $display("FSM=%0d  bit_cnt=%0d  clk_cnt=%0d  sda=%b  scl=%b  ack=%b",
             dut.u_i2c_master.current_state,
             dut.u_i2c_master.bit_cnt,
             dut.u_i2c_master.clk_cnt,
             sda,
             scl,
             dut.u_i2c_master.ack_val);
end

//------------------------------------------------------
// Dump
//------------------------------------------------------

initial
begin
    $dumpfile("tb_axi4_lite_top.vcd");
    $dumpvars(0,tb_axi4_lite_top);
end


//------------------------------------------------------
// Timeout
//------------------------------------------------------

initial
begin
    #100000;

    $display("ERROR : Simulation Timeout");

    $finish;
end

endmodule
