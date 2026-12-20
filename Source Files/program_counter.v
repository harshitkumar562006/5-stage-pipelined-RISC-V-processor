`timescale 1ns / 1ps

module program_counter #(
    parameter [31:0] RESET_PC = 32'h0000_0000
) (
    input  wire        clk,
    input  wire        rst,          // active high reset
    input  wire        hold,         // hold value by hazard section
    input  wire        redirect,     // if branch or jump happens
    input  wire [31:0] redirect_pc,
    output reg  [31:0] pc,
    output wire [31:0] pc_next
);
    assign pc_next = rst      ? RESET_PC    :
                     redirect ? redirect_pc :
                     hold     ? pc          :
                                pc + 32'd4;

    always @(posedge clk)
        pc <= pc_next;
endmodule
