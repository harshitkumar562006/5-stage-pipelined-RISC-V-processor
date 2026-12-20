`timescale 1ns / 1ps

module riscv_top #(
    parameter [31:0]  RESET_PC   = 32'h0000_0000,
    parameter integer IMEM_WORDS = 1024,
    parameter integer DMEM_WORDS = 1024,
    parameter         IMEM_FILE  = "instr.mem",
    parameter         DMEM_FILE  = ""
) (
    input  wire        clk,
    input  wire        rst,
    output wire        halted,
    output wire [3:0]  trap_cause,
    output wire [31:0] trap_pc,
    output wire        retire_valid,
    output wire [31:0] retire_pc,
    output wire [31:0] retire_instr,
    output wire        retire_rd_we,
    output wire [4:0]  retire_rd,
    output wire [31:0] retire_rd_data
);
    wire [31:0] imem_addr, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata;
    wire        dmem_ren;
    wire [3:0]  dmem_wstrb;

    riscv_core #(.RESET_PC(RESET_PC)) u_core (
        .clk(clk), .rst(rst),
        .imem_addr(imem_addr), .imem_rdata(imem_rdata),
        .dmem_addr(dmem_addr), .dmem_ren(dmem_ren), .dmem_wstrb(dmem_wstrb),
        .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata),
        .halted(halted), .trap_cause(trap_cause), .trap_pc(trap_pc),
        .retire_valid(retire_valid), .retire_pc(retire_pc), .retire_instr(retire_instr),
        .retire_rd_we(retire_rd_we), .retire_rd(retire_rd), .retire_rd_data(retire_rd_data)
    );

    instruction_memory #(.DEPTH_WORDS(IMEM_WORDS), .INIT_FILE(IMEM_FILE)) u_imem (
        .clk(clk), .addr(imem_addr), .rdata(imem_rdata)
    );

    data_memory #(.DEPTH_WORDS(DMEM_WORDS), .INIT_FILE(DMEM_FILE)) u_dmem (
        .clk(clk), .ren(dmem_ren), .wstrb(dmem_wstrb), .addr(dmem_addr),
        .wdata(dmem_wdata), .rdata(dmem_rdata)
    );
endmodule
