`timescale 1ns / 1ps

module branch_unit (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  funct3,
    output reg         taken
);
    wire eq  = (a == b);
    wire lt  = ($signed(a) < $signed(b));
    wire ltu = (a < b);

    always @(*) begin
        case (funct3)
            3'b000:  taken = eq;     // BEQ
            3'b001:  taken = !eq;    // BNE
            3'b100:  taken = lt;     // BLT
            3'b101:  taken = !lt;    // BGE
            3'b110:  taken = ltu;    // BLTU
            3'b111:  taken = !ltu;   // BGEU
            default: taken = 1'b0;
        endcase
    end
endmodule
