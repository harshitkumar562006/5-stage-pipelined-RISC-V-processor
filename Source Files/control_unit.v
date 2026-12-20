`timescale 1ns / 1ps
//Instruction (opcode, funct3, funct7);

module control_unit (
    input  wire [31:0] instr,
    output reg         reg_write,
    output reg         mem_read,
    output reg         mem_write,
    output reg         branch,
    output reg         jal,
    output reg         jalr,
    output reg  [1:0]  alu_src_a,   
    output reg         alu_src_b,   
    output reg         wb_pc4,     
    output reg  [1:0]  alu_op,      
    output reg         uses_rs1,
    output reg         uses_rs2,
    output reg         illegal,
    output reg         ecall,
    output reg         ebreak
);
    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];
    wire [6:0] funct7 = instr[31:25];

    always @(*) begin
        reg_write = 1'b0; mem_read  = 1'b0; mem_write = 1'b0;
        branch    = 1'b0; jal       = 1'b0; jalr      = 1'b0;
        alu_src_a = 2'd0; alu_src_b = 1'b0; wb_pc4    = 1'b0;
        alu_op    = 2'd0; uses_rs1  = 1'b0; uses_rs2  = 1'b0;
        illegal   = 1'b0; ecall     = 1'b0; ebreak    = 1'b0;

        case (opcode)
            7'b0110011: begin                       // register-register
                reg_write = 1'b1; alu_op = 2'd2;
                uses_rs1  = 1'b1; uses_rs2 = 1'b1;
                illegal   = !((funct7 == 7'b0000000) ||
                              ((funct7 == 7'b0100000) &&
                               ((funct3 == 3'b000) || (funct3 == 3'b101))));
            end
            7'b0010011: begin                       // register-immediate
                reg_write = 1'b1; alu_op = 2'd3; alu_src_b = 1'b1;
                uses_rs1  = 1'b1;
                if (funct3 == 3'b001)
                    illegal = (funct7 != 7'b0000000);
                else if (funct3 == 3'b101)
                    illegal = (funct7 != 7'b0000000) && (funct7 != 7'b0100000);
            end
            7'b0000011: begin                       // load
                reg_write = 1'b1; mem_read = 1'b1; alu_src_b = 1'b1;
                uses_rs1  = 1'b1;
                illegal   = (funct3 == 3'b011) || (funct3 == 3'b110) || (funct3 == 3'b111);
            end
            7'b0100011: begin                       // store
                mem_write = 1'b1; alu_src_b = 1'b1;
                uses_rs1  = 1'b1; uses_rs2 = 1'b1;
                illegal   = (funct3 > 3'b010);
            end
            7'b1100011: begin                       // conditional branches
                branch    = 1'b1;
                uses_rs1  = 1'b1; uses_rs2 = 1'b1;
                illegal   = (funct3 == 3'b010) || (funct3 == 3'b011);
            end
            7'b1101111: begin                       // JAL
                reg_write = 1'b1; jal = 1'b1; wb_pc4 = 1'b1;
            end
            7'b1100111: begin                       // JALR
                reg_write = 1'b1; jalr = 1'b1; wb_pc4 = 1'b1;
                uses_rs1  = 1'b1;
                illegal   = (funct3 != 3'b000);
            end
            7'b0110111: begin                       // LUI 
                reg_write = 1'b1; alu_src_a = 2'd2; alu_src_b = 1'b1;
            end
            7'b0010111: begin                       // AUIPC = PC + imm
                reg_write = 1'b1; alu_src_a = 2'd1; alu_src_b = 1'b1;
            end
            7'b0001111:                             //no-op
                illegal = (funct3 != 3'b000);
            7'b1110011: begin                      
                if      (instr == 32'h0000_0073) ecall  = 1'b1;
                else if (instr == 32'h0010_0073) ebreak = 1'b1;
                else                             illegal = 1'b1;
            end
            default: illegal = 1'b1;
        endcase

        if (illegal) begin                        
            reg_write = 1'b0; mem_read = 1'b0; mem_write = 1'b0;
            branch    = 1'b0; jal      = 1'b0; jalr      = 1'b0;
            uses_rs1  = 1'b0; uses_rs2 = 1'b0;
        end
    end
endmodule
