`timescale 1ns / 1ps

module load_align (
    input  wire [31:0] rdata,
    input  wire [1:0]  offset,
    input  wire [2:0]  funct3,
    output reg  [31:0] data
);
    wire [7:0]  b = rdata[8*offset +: 8];
    wire [15:0] h = offset[1] ? rdata[31:16] : rdata[15:0];

    always @(*) begin
        case (funct3)
            3'b000:  data = {{24{b[7]}}, b};     // Load byte
            3'b001:  data = {{16{h[15]}}, h};    // load halfword
            3'b100:  data = {24'd0, b};          // Load byte unsigned
            3'b101:  data = {16'd0, h};          // Load halfword unsigned
            default: data = rdata;               // load word
        endcase
    end
endmodule
