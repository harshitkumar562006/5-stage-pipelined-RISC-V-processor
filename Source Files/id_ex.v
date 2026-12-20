`timescale 1ns / 1ps

module id_ex (
    input  wire        clk,
    input  wire        rst,
    input  wire        bubble,

    input  wire        valid_in,
    input  wire [31:0] pc_in, pc4_in, instr_in,
    input  wire [31:0] rs1_data_in, rs2_data_in, imm_in,
    input  wire [4:0]  rs1_in, rs2_in, rd_in,
    input  wire        reg_write_in, mem_read_in, mem_write_in,
    input  wire        branch_in, jal_in, jalr_in,
    input  wire [1:0]  alu_src_a_in,
    input  wire        alu_src_b_in, wb_pc4_in,
    input  wire [1:0]  alu_op_in,
    input  wire        illegal_in, ecall_in, ebreak_in,

    output reg         valid_out,
    output reg  [31:0] pc_out, pc4_out, instr_out,
    output reg  [31:0] rs1_data_out, rs2_data_out, imm_out,
    output reg  [4:0]  rs1_out, rs2_out, rd_out,
    output reg         reg_write_out, mem_read_out, mem_write_out,
    output reg         branch_out, jal_out, jalr_out,
    output reg  [1:0]  alu_src_a_out,
    output reg         alu_src_b_out, wb_pc4_out,
    output reg  [1:0]  alu_op_out,
    output reg         illegal_out, ecall_out, ebreak_out
);
    localparam [31:0] NOP = 32'h0000_0013;

    always @(posedge clk) begin
        if (rst || bubble) begin
            valid_out     <= 1'b0;
            pc_out        <= 32'd0;  pc4_out      <= 32'd0;  instr_out <= NOP;
            rs1_data_out  <= 32'd0;  rs2_data_out <= 32'd0;  imm_out   <= 32'd0;
            rs1_out       <= 5'd0;   rs2_out      <= 5'd0;   rd_out    <= 5'd0;
            reg_write_out <= 1'b0;   mem_read_out <= 1'b0;   mem_write_out <= 1'b0;
            branch_out    <= 1'b0;   jal_out      <= 1'b0;   jalr_out  <= 1'b0;
            alu_src_a_out <= 2'd0;   alu_src_b_out <= 1'b0;  wb_pc4_out <= 1'b0;
            alu_op_out    <= 2'd0;
            illegal_out   <= 1'b0;   ecall_out    <= 1'b0;   ebreak_out <= 1'b0;
        end else begin
            valid_out     <= valid_in;
            pc_out        <= pc_in;        pc4_out      <= pc4_in;      instr_out <= instr_in;
            rs1_data_out  <= rs1_data_in;  rs2_data_out <= rs2_data_in; imm_out   <= imm_in;
            rs1_out       <= rs1_in;       rs2_out      <= rs2_in;      rd_out    <= rd_in;
            reg_write_out <= reg_write_in; mem_read_out <= mem_read_in; mem_write_out <= mem_write_in;
            branch_out    <= branch_in;    jal_out      <= jal_in;      jalr_out  <= jalr_in;
            alu_src_a_out <= alu_src_a_in; alu_src_b_out <= alu_src_b_in; wb_pc4_out <= wb_pc4_in;
            alu_op_out    <= alu_op_in;
            illegal_out   <= illegal_in;   ecall_out    <= ecall_in;    ebreak_out <= ebreak_in;
        end
    end
endmodule
