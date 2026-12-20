`timescale 1ns / 1ps

module alu_control (
    input  wire [1:0] alu_op,
    input  wire [2:0] funct3,
    input  wire       funct7_5,
    output reg  [3:0] alu_ctrl
);
    localparam [3:0] ADD = 4'd0, SUB = 4'd1, AND_ = 4'd2, OR_ = 4'd3, XOR_ = 4'd4,
                     SLL = 4'd5, SRL = 4'd6, SRA = 4'd7, SLT = 4'd8, SLTU = 4'd9;
    wire r_type = (alu_op == 2'd2);

    always @(*) begin
        alu_ctrl = ADD;              
        if (alu_op[1]) begin            
            case (funct3)
                3'b000: alu_ctrl = (r_type && funct7_5) ? SUB : ADD;
                3'b001: alu_ctrl = SLL;
                3'b010: alu_ctrl = SLT;
                3'b011: alu_ctrl = SLTU;
                3'b100: alu_ctrl = XOR_;
                3'b101: alu_ctrl = funct7_5 ? SRA : SRL;
                3'b110: alu_ctrl = OR_;
                3'b111: alu_ctrl = AND_;
                default: alu_ctrl = ADD;
            endcase
        end
    end
endmodule
