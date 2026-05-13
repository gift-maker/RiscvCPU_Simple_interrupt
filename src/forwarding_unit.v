`timescale 1ns/1ps

module forwarding_unit (
    input  [4:0] id_ex_rs1,
    input  [4:0] id_ex_rs2,
    input  [4:0] ex_mem_rd,
    input        ex_mem_reg_write,
    input  [4:0] mem_wb_rd,
    input        mem_wb_reg_write,
    output reg [1:0] forwardA,  // 00=寄存器堆 10=EX/MEM 01=MEM/WB
    output reg [1:0] forwardB
);
// //规则再说一遍：

// 默认 forwardA = 2'b00，forwardB = 2'b00（从寄存器堆读）
// EX-EX 优先级高：上一条指令结果还在 EX/MEM，直接转发
// MEM-EX 优先级低：两条之前的结果在 MEM/WB，转发

// 你来写 always @(*) 块，注意：

// 两组 if 各自独立判断 rs1 和 rs2
// EX-EX 的 if 写在前面，MEM-EX 的 if 写在后面
// rd == 0 不能转发（x0 永远是 0）
always @(*) begin
    // forwardA
    if (ex_mem_reg_write && ex_mem_rd != 0 && ex_mem_rd == id_ex_rs1)
        forwardA = 2'b10; // EX-EX 转发
    else if (mem_wb_reg_write && mem_wb_rd != 0 && mem_wb_rd == id_ex_rs1)
        forwardA = 2'b01; // MEM-EX 转发
    else
        forwardA = 2'b00; // 从寄存器堆读

    // forwardB
    if (ex_mem_reg_write && ex_mem_rd != 0 && ex_mem_rd == id_ex_rs2)
        forwardB = 2'b10; // EX-EX 转发
    else if (mem_wb_reg_write && mem_wb_rd != 0 && mem_wb_rd == id_ex_rs2)
        forwardB = 2'b01; // MEM-EX 转发
    else
        forwardB = 2'b00; // 从寄存器堆读
end
endmodule