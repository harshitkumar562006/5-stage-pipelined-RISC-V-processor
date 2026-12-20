`timescale 1ns / 1ps
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_ctrl,
    output reg  [31:0] result
);

    wire signed [31:0] a_signed = a;
    wire        [31:0] sra_res  = a_signed >>> b[4:0];

    always @(*) begin
        case (alu_ctrl)
            4'd0: result = a + b;
            4'd1: result = a - b;
            4'd2: result = a & b;
            4'd3: result = a | b;
            4'd4: result = a ^ b;
            4'd5: result = a << b[4:0];
            4'd6: result = a >> b[4:0];
            4'd7: result = sra_res;
            4'd8: result = {31'd0, $signed(a) < $signed(b)};
            4'd9: result = {31'd0, a < b};
            default: result = 32'd0;
        endcase
    end
endmodule
