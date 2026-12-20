`timescale 1ns / 1ps

module if_id (
    input  wire        clk,
    input  wire        rst,
    input  wire        flush,
    input  wire        stall,
    input  wire [31:0] pc_in,
    input  wire [31:0] instr_in,
    output reg         valid_out,     
    output reg  [31:0] pc_out,
    output reg  [31:0] pc4_out,
    output reg  [31:0] instr_out
);
    localparam [31:0] NOP = 32'h0000_0013;  

    always @(posedge clk) begin
        if (rst || flush) begin
            valid_out <= 1'b0;
            pc_out    <= 32'd0;
            pc4_out   <= 32'd0;
            instr_out <= NOP;
        end else if (!stall) begin
            valid_out <= 1'b1;
            pc_out    <= pc_in;
            pc4_out   <= pc_in + 32'd4;
            instr_out <= instr_in;
        end
    end
endmodule
