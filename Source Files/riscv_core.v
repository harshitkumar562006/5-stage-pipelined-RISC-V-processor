`timescale 1ns / 1ps

module riscv_core #(
    parameter [31:0] RESET_PC = 32'h0000_0000
) (
    input  wire        clk,
    input  wire        rst,                

    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,       

    output wire [31:0] dmem_addr,
    output wire        dmem_ren,
    output wire [3:0]  dmem_wstrb,
    output wire [31:0] dmem_wdata,
    input  wire [31:0] dmem_rdata,      

    output reg         halted,
    output reg  [3:0]  trap_cause,          
    output reg  [31:0] trap_pc,
   //for verification purpose
    output wire        retire_valid,
    output wire [31:0] retire_pc,
    output wire [31:0] retire_instr,
    output wire        retire_rd_we,
    output wire [4:0]  retire_rd,
    output wire [31:0] retire_rd_data
);
    //signals
    // hazard / control
    wire        load_use_stall, ex_redirect, ex_trap;
    wire        stall, flush, fetch_stop;
    wire [31:0] ex_target;
    wire [1:0]  forward_a, forward_b;
    // IF
    wire [31:0] if_pc;
    // IF/ID
    wire        if_id_valid;
    wire [31:0] if_id_pc, if_id_pc4, if_id_instr;
    // ID
    wire [4:0]  id_rs1, id_rs2, id_rd;
    wire [31:0] id_rs1_data, id_rs2_data, id_imm;
    wire        id_reg_write, id_mem_read, id_mem_write, id_branch, id_jal, id_jalr;
    wire [1:0]  id_alu_src_a, id_alu_op;
    wire        id_alu_src_b, id_wb_pc4, id_uses_rs1, id_uses_rs2;
    wire        id_illegal, id_ecall, id_ebreak;
    // ID/EX
    wire        id_ex_valid;
    wire [31:0] id_ex_pc, id_ex_pc4, id_ex_instr, id_ex_rs1_data, id_ex_rs2_data, id_ex_imm;
    wire [4:0]  id_ex_rs1, id_ex_rs2, id_ex_rd;
    wire        id_ex_reg_write, id_ex_mem_read, id_ex_mem_write;
    wire        id_ex_branch, id_ex_jal, id_ex_jalr, id_ex_alu_src_b, id_ex_wb_pc4;
    wire [1:0]  id_ex_alu_src_a, id_ex_alu_op;
    wire        id_ex_illegal, id_ex_ecall, id_ex_ebreak;
    // EX/MEM
    wire        ex_mem_valid;
    wire [31:0] ex_mem_pc, ex_mem_pc4, ex_mem_instr, ex_mem_alu_result, ex_mem_store_data;
    wire [4:0]  ex_mem_rd;
    wire        ex_mem_reg_write, ex_mem_mem_read, ex_mem_mem_write, ex_mem_wb_pc4, ex_mem_trap;
    wire [3:0]  ex_mem_cause;
    // MEM/WB
    wire        mem_wb_valid;
    wire [31:0] mem_wb_pc, mem_wb_pc4, mem_wb_instr, mem_wb_alu_result;
    wire [4:0]  mem_wb_rd;
    wire        mem_wb_reg_write, mem_wb_mem_read, mem_wb_wb_pc4, mem_wb_trap;
    wire [3:0]  mem_wb_cause;
    wire [31:0] wb_load_data, wb_data;

    //pipeline control
   
    assign fetch_stop = ex_trap || ex_mem_trap || mem_wb_trap || halted;
    assign flush      = ex_redirect || fetch_stop;
    assign stall      = load_use_stall && !flush;

    // IF
    program_counter #(.RESET_PC(RESET_PC)) u_pc (
        .clk(clk), .rst(rst),
        .hold(stall || fetch_stop),
        .redirect(ex_redirect), .redirect_pc(ex_target),
        .pc(if_pc), .pc_next(imem_addr)
    );

    if_id u_if_id (
        .clk(clk), .rst(rst), .flush(flush), .stall(stall),
        .pc_in(if_pc), .instr_in(imem_rdata),
        .valid_out(if_id_valid), .pc_out(if_id_pc), .pc4_out(if_id_pc4),
        .instr_out(if_id_instr)
    );

    //ID
    control_unit u_control (
        .instr(if_id_instr),
        .reg_write(id_reg_write), .mem_read(id_mem_read), .mem_write(id_mem_write),
        .branch(id_branch), .jal(id_jal), .jalr(id_jalr),
        .alu_src_a(id_alu_src_a), .alu_src_b(id_alu_src_b), .wb_pc4(id_wb_pc4),
        .alu_op(id_alu_op), .uses_rs1(id_uses_rs1), .uses_rs2(id_uses_rs2),
        .illegal(id_illegal), .ecall(id_ecall), .ebreak(id_ebreak)
    );

    assign id_rs1 = id_uses_rs1  ? if_id_instr[19:15] : 5'd0;
    assign id_rs2 = id_uses_rs2  ? if_id_instr[24:20] : 5'd0;
    assign id_rd  = id_reg_write ? if_id_instr[11:7]  : 5'd0;

    immediate_generator u_immgen (.instr(if_id_instr), .imm(id_imm));

    register_file u_regfile (
        .clk(clk), .rst(rst),
        .we(mem_wb_reg_write), .waddr(mem_wb_rd), .wdata(wb_data),
        .raddr1(id_rs1), .raddr2(id_rs2),
        .rdata1(id_rs1_data), .rdata2(id_rs2_data)
    );

    hazard_detection_unit u_hazard (
        .if_id_rs1(id_rs1), .if_id_rs2(id_rs2),
        .if_id_uses_rs1(id_uses_rs1), .if_id_uses_rs2(id_uses_rs2),
        .id_ex_mem_read(id_ex_mem_read), .id_ex_rd(id_ex_rd),
        .load_use_stall(load_use_stall)
    );

    id_ex u_id_ex (
        .clk(clk), .rst(rst),
        .bubble(flush || stall || !if_id_valid),
        .valid_in(if_id_valid), .pc_in(if_id_pc), .pc4_in(if_id_pc4), .instr_in(if_id_instr),
        .rs1_data_in(id_rs1_data), .rs2_data_in(id_rs2_data), .imm_in(id_imm),
        .rs1_in(id_rs1), .rs2_in(id_rs2), .rd_in(id_rd),
        .reg_write_in(id_reg_write && (id_rd != 5'd0)),
        .mem_read_in(id_mem_read), .mem_write_in(id_mem_write),
        .branch_in(id_branch), .jal_in(id_jal), .jalr_in(id_jalr),
        .alu_src_a_in(id_alu_src_a), .alu_src_b_in(id_alu_src_b), .wb_pc4_in(id_wb_pc4),
        .alu_op_in(id_alu_op),
        .illegal_in(id_illegal), .ecall_in(id_ecall), .ebreak_in(id_ebreak),
        .valid_out(id_ex_valid), .pc_out(id_ex_pc), .pc4_out(id_ex_pc4), .instr_out(id_ex_instr),
        .rs1_data_out(id_ex_rs1_data), .rs2_data_out(id_ex_rs2_data), .imm_out(id_ex_imm),
        .rs1_out(id_ex_rs1), .rs2_out(id_ex_rs2), .rd_out(id_ex_rd),
        .reg_write_out(id_ex_reg_write), .mem_read_out(id_ex_mem_read),
        .mem_write_out(id_ex_mem_write),
        .branch_out(id_ex_branch), .jal_out(id_ex_jal), .jalr_out(id_ex_jalr),
        .alu_src_a_out(id_ex_alu_src_a), .alu_src_b_out(id_ex_alu_src_b),
        .wb_pc4_out(id_ex_wb_pc4), .alu_op_out(id_ex_alu_op),
        .illegal_out(id_ex_illegal), .ecall_out(id_ex_ecall), .ebreak_out(id_ex_ebreak)
    );

    //EX
    wire [2:0]  ex_funct3 = id_ex_instr[14:12];
    wire [3:0]  ex_alu_ctrl;
    wire [31:0] ex_alu_result;
    wire        ex_cond_true;

    forwarding_unit u_forward (
        .id_ex_rs1(id_ex_rs1), .id_ex_rs2(id_ex_rs2),
        .ex_mem_rd(ex_mem_rd), .ex_mem_reg_write(ex_mem_reg_write),
        .ex_mem_mem_read(ex_mem_mem_read),
        .mem_wb_rd(mem_wb_rd), .mem_wb_reg_write(mem_wb_reg_write),
        .forward_a(forward_a), .forward_b(forward_b)
    );

    wire [31:0] mem_forward_data = ex_mem_wb_pc4 ? ex_mem_pc4 : ex_mem_alu_result;

    wire [31:0] ex_rs1_value = (forward_a == 2'b10) ? mem_forward_data :
                               (forward_a == 2'b01) ? wb_data : id_ex_rs1_data;
    wire [31:0] ex_rs2_value = (forward_b == 2'b10) ? mem_forward_data :
                               (forward_b == 2'b01) ? wb_data : id_ex_rs2_data;

    wire [31:0] ex_alu_a = (id_ex_alu_src_a == 2'd1) ? id_ex_pc :
                           (id_ex_alu_src_a == 2'd2) ? 32'd0    : ex_rs1_value;
    wire [31:0] ex_alu_b = id_ex_alu_src_b ? id_ex_imm : ex_rs2_value;

    alu_control u_alu_control (
        .alu_op(id_ex_alu_op), .funct3(ex_funct3), .funct7_5(id_ex_instr[30]),
        .alu_ctrl(ex_alu_ctrl)
    );
    alu u_alu (.a(ex_alu_a), .b(ex_alu_b), .alu_ctrl(ex_alu_ctrl), .result(ex_alu_result));
    branch_unit u_branch (.a(ex_rs1_value), .b(ex_rs2_value), .funct3(ex_funct3),
                          .taken(ex_cond_true));

    wire [31:0] ex_pc_rel  = id_ex_pc + id_ex_imm;                  // branch / JAL
    wire [31:0] ex_jalr    = (ex_rs1_value + id_ex_imm) & ~32'd1;   
    assign      ex_target  = id_ex_jalr ? ex_jalr : ex_pc_rel;

    wire ex_takes = id_ex_jal || id_ex_jalr || (id_ex_branch && ex_cond_true);

    wire ex_misaligned_target = ex_takes && ex_target[1];
    wire ex_misaligned_data   = (ex_funct3[1:0] == 2'b01 && ex_alu_result[0]) ||
                                (ex_funct3[1:0] == 2'b10 && ex_alu_result[1:0] != 2'b00);
    wire ex_load_misaligned   = id_ex_mem_read  && ex_misaligned_data;
    wire ex_store_misaligned  = id_ex_mem_write && ex_misaligned_data;

    assign ex_trap = id_ex_illegal || id_ex_ecall || id_ex_ebreak ||
                     ex_misaligned_target || ex_load_misaligned || ex_store_misaligned;
    assign ex_redirect = ex_takes && !ex_trap;

    wire [3:0] ex_cause = id_ex_illegal        ? 4'd2  :
                          id_ex_ebreak         ? 4'd3  :
                          id_ex_ecall          ? 4'd11 :
                          ex_misaligned_target ? 4'd0  :
                          ex_load_misaligned   ? 4'd4  :
                          ex_store_misaligned  ? 4'd6  : 4'd0;

    ex_mem u_ex_mem (
        .clk(clk), .rst(rst),
        .valid_in(id_ex_valid), .pc_in(id_ex_pc), .pc4_in(id_ex_pc4), .instr_in(id_ex_instr),
        .alu_result_in(ex_alu_result), .store_data_in(ex_rs2_value), .rd_in(id_ex_rd),
        .reg_write_in(id_ex_reg_write && !ex_trap),
        .mem_read_in(id_ex_mem_read && !ex_trap),
        .mem_write_in(id_ex_mem_write && !ex_trap),
        .wb_pc4_in(id_ex_wb_pc4), .trap_in(ex_trap), .cause_in(ex_cause),
        .valid_out(ex_mem_valid), .pc_out(ex_mem_pc), .pc4_out(ex_mem_pc4),
        .instr_out(ex_mem_instr), .alu_result_out(ex_mem_alu_result),
        .store_data_out(ex_mem_store_data), .rd_out(ex_mem_rd),
        .reg_write_out(ex_mem_reg_write), .mem_read_out(ex_mem_mem_read),
        .mem_write_out(ex_mem_mem_write), .wb_pc4_out(ex_mem_wb_pc4),
        .trap_out(ex_mem_trap), .cause_out(ex_mem_cause)
    );

    //MEM
    wire [3:0] mem_strobes;
    store_align u_store_align (
        .data(ex_mem_store_data), .offset(ex_mem_alu_result[1:0]),
        .size(ex_mem_instr[13:12]), .wdata(dmem_wdata), .wstrb(mem_strobes)
    );
    assign dmem_addr  = ex_mem_alu_result;
    assign dmem_ren   = ex_mem_mem_read;
    assign dmem_wstrb = (ex_mem_mem_write && !rst) ? mem_strobes : 4'b0000;

    mem_wb u_mem_wb (
        .clk(clk), .rst(rst),
        .valid_in(ex_mem_valid), .pc_in(ex_mem_pc), .pc4_in(ex_mem_pc4),
        .instr_in(ex_mem_instr), .alu_result_in(ex_mem_alu_result), .rd_in(ex_mem_rd),
        .reg_write_in(ex_mem_reg_write), .mem_read_in(ex_mem_mem_read),
        .wb_pc4_in(ex_mem_wb_pc4), .trap_in(ex_mem_trap), .cause_in(ex_mem_cause),
        .valid_out(mem_wb_valid), .pc_out(mem_wb_pc), .pc4_out(mem_wb_pc4),
        .instr_out(mem_wb_instr), .alu_result_out(mem_wb_alu_result), .rd_out(mem_wb_rd),
        .reg_write_out(mem_wb_reg_write), .mem_read_out(mem_wb_mem_read),
        .wb_pc4_out(mem_wb_wb_pc4), .trap_out(mem_wb_trap), .cause_out(mem_wb_cause)
    );

    // WB
    load_align u_load_align (
        .rdata(dmem_rdata), .offset(mem_wb_alu_result[1:0]),
        .funct3(mem_wb_instr[14:12]), .data(wb_load_data)
    );
    assign wb_data = mem_wb_mem_read ? wb_load_data :
                     mem_wb_wb_pc4   ? mem_wb_pc4   : mem_wb_alu_result;

    always @(posedge clk) begin
        if (rst) begin
            halted     <= 1'b0;
            trap_cause <= 4'd0;
            trap_pc    <= 32'd0;
        end else if (mem_wb_trap && !halted) begin
            halted     <= 1'b1;
            trap_cause <= mem_wb_cause;
            trap_pc    <= mem_wb_pc;
        end
    end

    assign retire_valid   = mem_wb_valid && !mem_wb_trap;
    assign retire_pc      = mem_wb_pc;
    assign retire_instr   = mem_wb_instr;
    assign retire_rd_we   = mem_wb_reg_write;
    assign retire_rd      = mem_wb_rd;
    assign retire_rd_data = wb_data;
endmodule
