//==============================================================================
// File Name    : tb_axi4_lite_top.v
// Block Name   : tb_axi4_lite_top
// Project      : AXI_PC / AXI_I2C
// Language     : Verilog HDL
//==============================================================================
`timescale 1ns/1ps

module tb_axi4_lite_top;

parameter ADDR_WIDTH = 32;
parameter DATA_WIDTH = 32;

reg                     ACLK;
reg                     ARESETn;
reg                     start;
reg                     write;
reg [ADDR_WIDTH-1:0]    addr;
reg [DATA_WIDTH-1:0]    wr_data;
wire [DATA_WIDTH-1:0]   rd_data;
wire                    done;

tri1 sda;
tri1 scl;
pullup(sda);
pullup(scl);

axi4_lite_top #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .SYS_CLK_FREQ(50_000_000)
) dut (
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

// Self-contained behavioral I2C slave responder (SLAVE_ADDR = 7'h50, READ BYTE = 8'h3C)
reg [2:0] slv_state;
reg [2:0] slv_bit;
reg [7:0] slv_addr_sh;
reg [7:0] slv_rx_data;
reg [7:0] slv_tx_sh;
reg       slv_rw;
reg       slv_match;
reg       sda_drv_en;
reg       sda_drv_val;
assign sda = (sda_drv_en && !sda_drv_val) ? 1'b0 : 1'bz;

always @(negedge sda or negedge ARESETn) begin
    if (!ARESETn) begin
        slv_state   <= 3'd0;
        slv_bit     <= 3'd0;
        slv_addr_sh <= 8'd0;
        slv_rx_data <= 8'd0;
        slv_tx_sh   <= 8'h3C;
        slv_rw      <= 1'b0;
        slv_match   <= 1'b0;
        sda_drv_en  <= 1'b0;
        sda_drv_val <= 1'b1;
    end else if (scl === 1'b1) begin
        slv_state   <= 3'd1; // GET_ADDR
        slv_bit     <= 3'd0;
        slv_addr_sh <= 8'd0;
        slv_match   <= 1'b0;
        sda_drv_en  <= 1'b0;
    end
end

always @(posedge sda) begin
    if (ARESETn && (scl === 1'b1)) begin
        slv_state  <= 3'd0;
        sda_drv_en <= 1'b0;
    end
end

always @(posedge scl) begin
    if (ARESETn) begin
        case (slv_state)
            3'd1: begin
                slv_addr_sh <= {slv_addr_sh[6:0], sda};
                if (slv_bit == 3'd7) begin
                    slv_rw    <= sda;
                    slv_match <= (slv_addr_sh[6:0] == 7'h50);
                    slv_bit   <= 3'd0;
                    slv_state <= 3'd2;
                end else slv_bit <= slv_bit + 1'b1;
            end
            3'd2: begin
                if (slv_match) begin
                    slv_tx_sh <= 8'h3C;
                    slv_state <= slv_rw ? 3'd4 : 3'd3;
                end else slv_state <= 3'd0;
            end
            3'd3: begin
                slv_rx_data <= {slv_rx_data[6:0], sda};
                if (slv_bit == 3'd7) begin
                    slv_bit   <= 3'd0;
                    slv_state <= 3'd5;
                end else slv_bit <= slv_bit + 1'b1;
            end
            3'd4: begin
                if (slv_bit == 3'd7) begin
                    slv_bit   <= 3'd0;
                    slv_state <= 3'd5;
                end else slv_bit <= slv_bit + 1'b1;
            end
            3'd5: slv_state <= 3'd0;
            default: ;
        endcase
    end
end

always @(negedge scl) begin
    if (ARESETn) begin
        case (slv_state)
            3'd2: begin
                sda_drv_en  <= slv_match;
                sda_drv_val <= 1'b0;
            end
            3'd3: sda_drv_en <= 1'b0;
            3'd4: begin
                sda_drv_en  <= 1'b1;
                sda_drv_val <= slv_tx_sh[7];
                slv_tx_sh   <= {slv_tx_sh[6:0], 1'b0};
            end
            3'd5: begin
                sda_drv_en  <= !slv_rw;
                sda_drv_val <= 1'b0;
            end
            default: sda_drv_en <= 1'b0;
        endcase
    end
end

always #10 ACLK = ~ACLK;

initial begin
    ACLK = 0; ARESETn = 0; start = 0; write = 0; addr = 0; wr_data = 0;
    #100; ARESETn = 1; #100;

    // Example 1: I2C WRITE (SLAVE_ADDR=0x50, DATA=0xA5, CONTROL: start=1 stop=1 wr=0 -> 3'b011)
    axi_write(32'h10, 32'h00000050);
    axi_write(32'h08, 32'h000000A5);
    axi_write(32'h00, 32'b011);
    @(posedge dut.i2c_done);
    if (!dut.i2c_ack || slv_rx_data !== 8'hA5) begin
        $display("[FAIL] I2C Write failed: ack=%b rx=%02h", dut.i2c_ack, slv_rx_data);
        $finish;
    end
    $display("[PASS] I2C WRITE Completed (ACK=1, Slave RX=0x%02h)", slv_rx_data);

    #500;

    // Example 2: I2C READ (SLAVE_ADDR=0x50, CONTROL: start=1 stop=1 wr=1 -> 3'b111)
    axi_write(32'h10, 32'h00000050);
    axi_write(32'h00, 32'b111);
    @(posedge dut.i2c_done);
    repeat (2) @(posedge ACLK);
    axi_read(32'h0C);

    if (rd_data[7:0] !== 8'h3C) begin
        $display("[FAIL] Expected RXDATA=0x3c, got 0x%02h", rd_data[7:0]);
        $finish;
    end
    $display("[PASS] I2C READ Completed (RXDATA = 0x%02h)", rd_data[7:0]);
    $display("ALL AXI4-LITE I2C TESTS PASSED");
    #200;
    $finish;
end

task axi_write;
    input [31:0] address;
    input [31:0] data;
begin
    @(posedge ACLK);
    start <= 1'b1; write <= 1'b1; addr <= address; wr_data <= data;
    @(posedge ACLK);
    start <= 1'b0;
    wait(done);
    @(posedge ACLK);
    write <= 1'b0;
end
endtask

task axi_read;
    input [31:0] address;
begin
    @(posedge ACLK);
    start <= 1'b1; write <= 1'b0; addr <= address;
    @(posedge ACLK);
    start <= 1'b0;
    wait(done);
    @(posedge ACLK);
    $display("AXI READ Addr=%h Data=%h", address, rd_data);
end
endtask

initial begin
    $dumpfile("tb_axi4_lite_top.vcd");
    $dumpvars(0, tb_axi4_lite_top);
    #600000;
    $display("ERROR : Simulation Timeout");
    $finish;
end

endmodule
