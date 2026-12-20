`timescale 1ns / 1ps

module ex_mem (
    input  wire        clk,
    input  wire        rst,

    input  wire        valid_in,
    input  wire [31:0] pc_in, pc4_in, instr_in,
    input  wire [31:0] alu_result_in, store_data_in,
    input  wire [4:0]  rd_in,
    input  wire        reg_write_in, mem_read_in, mem_write_in, wb_pc4_in,
    input  wire        trap_in,
    input  wire [3:0]  cause_in,

    output reg         valid_out,
    output reg  [31:0] pc_out, pc4_out, instr_out,
    output reg  [31:0] alu_result_out, store_data_out,
    output reg  [4:0]  rd_out,
    output reg         reg_write_out, mem_read_out, mem_write_out, wb_pc4_out,
    output reg         trap_out,
    output reg  [3:0]  cause_out
);
    always @(posedge clk) begin
        if (rst) begin
            valid_out <= 1'b0;
            pc_out <= 32'd0; pc4_out <= 32'd0; instr_out <= 32'h0000_0013;
            alu_result_out <= 32'd0; store_data_out <= 32'd0; rd_out <= 5'd0;
            reg_write_out <= 1'b0; mem_read_out <= 1'b0; mem_write_out <= 1'b0;
            wb_pc4_out <= 1'b0; trap_out <= 1'b0; cause_out <= 4'd0;
        end else begin
            valid_out <= valid_in;
            pc_out <= pc_in; pc4_out <= pc4_in; instr_out <= instr_in;
            alu_result_out <= alu_result_in; store_data_out <= store_data_in;
            rd_out <= rd_in;
            reg_write_out <= reg_write_in; mem_read_out <= mem_read_in;
            mem_write_out <= mem_write_in; wb_pc4_out <= wb_pc4_in;
            trap_out <= trap_in; cause_out <= cause_in;
        end
    end
endmodule
