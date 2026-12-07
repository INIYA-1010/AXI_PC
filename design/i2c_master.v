//==============================================================================
// File Name    : i2c_master.v
// Block Name   : i2c_master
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
// Created On   : 20-Jul-2026
//==============================================================================
// Revision History
//------------------------------------------------------------------------------
// Version | Date        | Author     | Description
//------------------------------------------------------------------------------
// 1.0     | 20-Jul-2026 | INIYAVAN | Initial implementation
//==============================================================================


module i2c_master #(
    parameter ADDR_WIDTH   = 7,
    parameter DATA_WIDTH   = 8,
    parameter SYS_CLK_FREQ = 50_000_000,
    parameter I2C_BUS_FREQ = 100_000
)
(
    input  wire clk,
    input  wire rst_n,
    input  wire start,
    input  wire stop,
    input  wire [ADDR_WIDTH-1:0] addr,
    input  wire wr,
    input  wire [DATA_WIDTH-1:0] in_data,
    output reg  [DATA_WIDTH-1:0] out_data,
    output reg done,
    output wire ACK,
    inout sda,
    inout scl
);

localparam STATE_IDLE       = 4'd0;
localparam STATE_START      = 4'd1;
localparam STATE_ADDR       = 4'd2;
localparam STATE_ACK_ADDR   = 4'd3;
localparam STATE_WRITE_DATA = 4'd4;
localparam STATE_READ_DATA  = 4'd5;
localparam STATE_ACK_DATA   = 4'd6;
localparam STATE_STOP       = 4'd7;
localparam CLK_DIV_VAL =   SYS_CLK_FREQ/(I2C_BUS_FREQ*4);

reg [$clog2(CLK_DIV_VAL)-1:0] clk_cnt;
reg [3:0] current_state;
reg [3:0] bit_cnt;
reg [DATA_WIDTH-1:0] shift_reg;
reg sda_out;
reg sda_en;
reg scl_out;
reg ack_val;
reg ack_sampled;
always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        clk_cnt <= 0;
        scl_out <= 1'b1;
    end
    else if(current_state != STATE_IDLE)
    begin
        if(clk_cnt == CLK_DIV_VAL-1)
        begin
            clk_cnt <= 0;
            scl_out <= ~scl_out;
        end
        else
        begin
            clk_cnt <= clk_cnt + 1'b1;
        end
    end
    else
    begin
        clk_cnt <= 0;
        scl_out <= 1'b1;
    end
end
always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        current_state <= STATE_IDLE;
        bit_cnt   <= 4'd0;
        shift_reg <= 8'd0;
        sda_out <= 1'b1;
        sda_en  <= 1'b0;
        done <= 1'b0;
        out_data <= 8'd0;
        ack_val <= 1'b0;
        ack_sampled <= 1'b0;
    end
    else
    begin
        case(current_state)
STATE_IDLE:
begin
    done <= 1'b0;
    sda_en <= 1'b0;
    sda_out <= 1'b1;
    ack_sampled <= 1'b0;
    if(start)
    begin
        current_state <= STATE_START;
        shift_reg <= {addr,wr};
        bit_cnt <= 0;
    end
end
STATE_START:
begin
    sda_en  <= 1'b1;
    sda_out <= 1'b0;
    if((scl_out==1'b0) &&
       (clk_cnt==CLK_DIV_VAL/2))
    begin
        current_state <= STATE_ADDR;
    end
end
STATE_ADDR:
begin
    sda_en  <= 1'b1;
    sda_out <= shift_reg[7];
    if((scl_out==1'b0) &&
       (clk_cnt==CLK_DIV_VAL/2))
    begin
        if(bit_cnt==7)
        begin
           bit_cnt <= 0;
           sda_en <= 1'b0;
           ack_sampled <= 1'b0;
           current_state <= STATE_ACK_ADDR;
        end
        else
        begin
            bit_cnt <= bit_cnt + 1'b1;
            shift_reg <={shift_reg[6:0],1'b0};
        end
    end
end
STATE_ACK_ADDR:
begin
    sda_en <= 1'b0;
    if((scl_out==1'b1) && (clk_cnt==CLK_DIV_VAL/2))
    begin
        $display("------------------------------------------------");
        $display("ADDRESS ACK @ %0t", $time);
        $display("State      = %0d", current_state);
        $display("clk_cnt    = %0d", clk_cnt);
        $display("SCL        = %b", scl);
        $display("SDA        = %b", sda);
        $display("sda_en     = %b", sda_en);
        $display("Slave ACK? = %b", !sda);
        ack_val <= !sda;
        ack_sampled <= 1'b1;
    end
    else if(ack_sampled && (scl_out==1'b0) && (clk_cnt==CLK_DIV_VAL/2))
    begin
        ack_sampled <= 1'b0;
        if(!wr)
        begin
            shift_reg <= in_data;
            current_state <= STATE_WRITE_DATA;
        end
        else begin
            shift_reg <= 8'h00;
            current_state <= STATE_READ_DATA;
        end
    end
end
STATE_WRITE_DATA:
begin
    sda_en <= 1'b1;
    sda_out <= shift_reg[7];
    if((scl_out==1'b0) && (clk_cnt==CLK_DIV_VAL/2))
    begin
        if(bit_cnt==7)
        begin
            bit_cnt <= 0;
            sda_en <= 1'b0;
            ack_sampled <= 1'b0;
            current_state <= STATE_ACK_DATA;
        end
        else
        begin
            bit_cnt <= bit_cnt + 1'b1;
            shift_reg <={shift_reg[6:0], 1'b0};
        end
    end
end
STATE_READ_DATA:
begin
    sda_en <= 1'b0;
    if((scl_out==1'b1) &&
       (clk_cnt==CLK_DIV_VAL/2))
    begin
        shift_reg <= {shift_reg[6:0], sda};
        if(bit_cnt==7)
        begin
            out_data <= {shift_reg[6:0], sda};
            bit_cnt <= 0;
            ack_sampled <= 1'b1;
        end
        else
        begin
            bit_cnt <= bit_cnt + 1'b1;
        end
    end
    else if(ack_sampled && (scl_out==1'b0) && (clk_cnt==1))
    begin
        ack_sampled <= 1'b0;
        current_state <= STATE_ACK_DATA;
    end
end
STATE_ACK_DATA:
begin
    if(!wr)
    begin
        sda_en <= 1'b0;
        if((scl_out==1'b1) &&
           (clk_cnt==CLK_DIV_VAL/2))
        begin
            $display("------------------------------------------------");
            $display("DATA ACK @ %0t", $time);
            $display("State      = %0d", current_state);
            $display("clk_cnt    = %0d", clk_cnt);
            $display("SCL        = %b", scl);
            $display("SDA        = %b", sda);
            $display("sda_en     = %b", sda_en);
            $display("Slave ACK? = %b", !sda);
            ack_val <= !sda;
            ack_sampled <= 1'b1;
        end
        else if(ack_sampled && (scl_out==1'b0) && (clk_cnt==CLK_DIV_VAL/2))
        begin
            ack_sampled <= 1'b0;
            if(stop)
            begin
                sda_en <= 1'b1;
                sda_out <= 1'b0;
                current_state <= STATE_STOP;
            end
            else
            begin
                done <= 1'b1;
                current_state <= STATE_IDLE;
            end
        end
    end
    else
    begin
        sda_en <= 1'b1;
        sda_out <= stop ? 1'b1 : 1'b0;
        if((scl_out==1'b1) &&
           (clk_cnt==CLK_DIV_VAL/2))
        begin
            ack_sampled <= 1'b1;
        end
        else if(ack_sampled && (scl_out==1'b0) && (clk_cnt==CLK_DIV_VAL/2))
        begin
            ack_sampled <= 1'b0;
            sda_out <= 1'b0;
            current_state <= STATE_STOP;
        end
    end
end
STATE_STOP:
begin
    sda_en <= 1'b1;
    if(scl_out==1'b0)
    begin
        sda_out <= 1'b0;
    end
    else if((scl_out==1'b1) && (clk_cnt==CLK_DIV_VAL/2))
    begin
        sda_out <= 1'b1;
        done <= 1'b1;
        current_state <= STATE_IDLE;
    end
end
default:begin
    current_state <= STATE_IDLE;
end
endcase
end
end
assign sda =(sda_en && (sda_out==1'b0))? 1'b0 : 1'bz;
assign scl =(scl_out==1'b0)? 1'b0 :1'bz;
assign ACK = ack_val;

endmodule

