`timescale 1ns / 1ps

module data_memory #(
    parameter integer DEPTH_WORDS = 1024,       
    parameter         INIT_FILE   = ""
) (
    input  wire        clk,
    input  wire        ren,
    input  wire [3:0]  wstrb,                  
   
    input  wire [31:0] addr,
  
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    localparam integer AW = $clog2(DEPTH_WORDS);
    reg [31:0] mem [0:DEPTH_WORDS-1];
    wire [AW-1:0] word = addr[AW+1:2];      

    initial begin
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk) begin
        if (wstrb[0]) mem[word][ 7: 0] <= wdata[ 7: 0];
        if (wstrb[1]) mem[word][15: 8] <= wdata[15: 8];
        if (wstrb[2]) mem[word][23:16] <= wdata[23:16];
        if (wstrb[3]) mem[word][31:24] <= wdata[31:24];
        if (ren)      rdata <= mem[word];
    end
endmodule
