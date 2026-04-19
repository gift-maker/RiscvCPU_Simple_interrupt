module pc_reg (
    input         clk,
    input         rst,
    input         stall,       // 来自 hazard_detection，冻结 PC
    input         flush,       // 来自控制冒险，跳转
    input  [31:0] flush_addr,  // 跳转目标地址
    output reg [31:0] pc
);
// rst   → pc = 0
// flush → pc = flush_addr
// stall → pc 不变
// 其他  → pc = pc + 4
always @(posedge clk or posedge rst) begin
    if (rst)
        pc <= 0;
    else if (flush)
        pc <= flush_addr;
    else if (!stall)
        pc <= pc + 4;
end
endmodule