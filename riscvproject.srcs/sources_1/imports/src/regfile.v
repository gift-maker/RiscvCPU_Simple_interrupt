`timescale 1ns/1ps

module regfile (
    input         clk,
    input         we,          // 写使能
    input  [4:0]  rs1, rs2,    // 两个读地址
    input  [4:0]  rd,          // 写地址
    input  [4:0]  dbg_addr,    // 调试读地址
    input  [31:0] wdata,       // 写数据
    output [31:0] rdata1,      // 读数据1
    output [31:0] rdata2,      // 读数据2
    output [31:0] dbg_data     // 调试读数据
);
    reg [31:0] regs [0:31];  // 寄存器 x0 恒为 0
// 两个 assign 读口（注意 x0 恒为 0 的处理）
// always 写口

 assign rdata1 = (rs1 == 5'b0)             ? 32'b0  :
                (we && rd == rs1 && rd != 0) ? wdata  :
                regs[rs1];

assign rdata2 = (rs2 == 5'b0)             ? 32'b0  :
                (we && rd == rs2 && rd != 0) ? wdata  :
                regs[rs2];

assign dbg_data = (dbg_addr == 5'b0)             ? 32'b0  :
                  (we && rd == dbg_addr && rd != 0) ? wdata  :
                  regs[dbg_addr];
    always @(posedge clk) begin
        if (we && rd != 0) // 写使能且写地址不为 x0
            regs[rd] <= wdata;
    end
endmodule