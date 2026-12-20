`timescale 1ns / 1ps

module instruction_memory #(
    parameter integer DEPTH_WORDS = 1024,      
    parameter         INIT_FILE   = "instr.mem"
) (
    input  wire        clk,
   
    input  wire [31:0] addr,                   

    output reg  [31:0] rdata
);
    localparam integer AW = $clog2(DEPTH_WORDS);
    reg [31:0] mem [0:DEPTH_WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH_WORDS; i = i + 1)
            mem[i] = 32'h0000_0013;          
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk)
        rdata <= mem[addr[AW+1:2]]; 
endmodule
