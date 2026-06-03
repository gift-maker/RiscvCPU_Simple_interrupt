`timescale 1ns/1ps

module forwarding_unit(
    input  [4:0] id_ex_rs1,
    input  [4:0] id_ex_rs2,

    input        ex_mem_reg_write,
    input  [4:0] ex_mem_rd,

    input        mem_wb_reg_write,
    input  [4:0] mem_wb_rd,

    output reg [1:0] forwardA,
    output reg [1:0] forwardB
);
always @(*) begin
    forwardA = 2'b00;
    forwardB = 2'b00;

    if (ex_mem_reg_write && (ex_mem_rd != 5'b0) && (ex_mem_rd == id_ex_rs1)) begin
        forwardA = 2'b10;
    end else if (mem_wb_reg_write && (mem_wb_rd != 5'b0) && (mem_wb_rd == id_ex_rs1)) begin
        forwardA = 2'b01;
    end

    if (ex_mem_reg_write && (ex_mem_rd != 5'b0) && (ex_mem_rd == id_ex_rs2)) begin
        forwardB = 2'b10;
    end else if (mem_wb_reg_write && (mem_wb_rd != 5'b0) && (mem_wb_rd == id_ex_rs2)) begin
        forwardB = 2'b01;
    end
end

endmodule