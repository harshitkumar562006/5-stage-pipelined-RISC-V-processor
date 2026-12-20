`timescale 1ns / 1ps

module store_align (
    input  wire [31:0] data,
    input  wire [1:0]  offset,       
    input  wire [1:0]  size,        
    output reg  [31:0] wdata,
    output reg  [3:0]  wstrb
);
    always @(*) begin
        case (size)
            2'b00: begin wdata = {4{data[7:0]}};  wstrb = 4'b0001 << offset; end
            2'b01: begin wdata = {2{data[15:0]}}; wstrb = offset[1] ? 4'b1100 : 4'b0011; end
            default: begin wdata = data;          wstrb = 4'b1111; end
        endcase
    end
endmodule
