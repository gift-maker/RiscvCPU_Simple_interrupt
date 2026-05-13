`timescale 1ns/1ps

module pc_reg (
    input         clk,
    input         rst,
    input         step_en,
    input         stall,       // 来自 hazard_detection，冻结 PC
    input         flush,       // 来自控制冒险，跳转
    input  [31:0] flush_addr,  // 跳转目标地址
    output reg [31:0] pc
);
always @(posedge clk or posedge rst) begin
    if (rst) begin
        pc <= 0;
    end else if (step_en) begin
        if (flush) begin
            pc <= flush_addr;
        end else if (!stall) begin
            pc <= pc + 4;
        end
    end
end
endmodule