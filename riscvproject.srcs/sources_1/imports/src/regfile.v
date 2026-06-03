`timescale 1ns/1ps

module regfile (
    input         clk,
    input         rst,
    input         we,
    input  [4:0]  rs1,
    input  [4:0]  rs2,
    input  [4:0]  rd,
    input  [31:0] wdata,
    output [31:0] rdata1,
    output [31:0] rdata2
);
    reg [31:0] regs [0:31];
    integer i;

    assign rdata1 = (rs1 == 5'b0) ? 32'b0 :
                    (we && (rd == rs1) && (rd != 5'b0)) ? wdata :
                    regs[rs1];

    assign rdata2 = (rs2 == 5'b0) ? 32'b0 :
                    (we && (rd == rs2) && (rd != 5'b0)) ? wdata :
                    regs[rs2];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end else if (we && (rd != 5'b0)) begin
            regs[rd] <= wdata;
        end
    end
endmodule