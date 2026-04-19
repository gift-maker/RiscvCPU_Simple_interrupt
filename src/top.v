module top (
    input clk,
    input rst
);
    //信号声明 
    wire [31:0] pc, pc_next;
    wire [31:0] inst;
    wire [31:0] rdata1, rdata2;
    wire [31:0] imm;
    wire [31:0] alu_a, alu_b, alu_result;
    wire [31:0] mem_rdata;
    wire [31:0] wb_data;
    wire        zero;
    wire [3:0]  alu_ctrl_out;

    // 控制信号
    wire reg_write, mem_read, mem_write;
    wire mem_to_reg, alu_src, branch, jump;
    wire [1:0] alu_op;

    // 分支/跳转
    wire        pc_src;        // 1=跳转, 0=PC+4
    wire [31:0] branch_target;
    wire [31:0] pc_plus4;


    wire negative,carry_out;
    reg branch_taken; 

    //模块实例化
    pc_reg u_pc (
        .clk(clk), .rst(rst),
        .stall(1'b0),          // 单周期暂时接0
        .flush(pc_src),
        .flush_addr(branch_target),
        .pc(pc)
    );

    imem u_imem (
        .addr(pc),
        .inst(inst)
    );

    ctrl u_ctrl (
        .opcode(inst[6:0]),
        .reg_write(reg_write), .mem_read(mem_read),
        .mem_write(mem_write), .mem_to_reg(mem_to_reg),
        .alu_src(alu_src),     .alu_op(alu_op),
        .branch(branch),       .jump(jump)
    );

    regfile u_regfile (
        .clk(clk),
        .we(reg_write),
        .rs1(inst[19:15]), .rs2(inst[24:20]),
        .rd(inst[11:7]),
        .wdata(wb_data),
        .rdata1(rdata1), .rdata2(rdata2)
    );

    imm_gen u_imm_gen (
        .inst(inst),
        .imm(imm)
    );

    alu_ctrl u_alu_ctrl (
        .aluop(alu_op),
        .funct3(inst[14:12]),
        .funct7_5(inst[30]),
        .alu_ctrl_out(alu_ctrl_out)
    );
    alu u_alu (
        .a(alu_a),
        .b(alu_b),
        .ctrl(alu_ctrl_out),
        .result(alu_result),
        .zero(zero),
        .negative(negative),
        .carry_out(carry_out)

    );
    dmem u_dmem (
        .clk(clk),
        .addr(alu_result),
        .wdata(rdata2),
        .rdata(mem_rdata),
        .mem_read(mem_read),
        .mem_write(mem_write)
    );
    assign alu_a = (inst[6:0] == 7'b0110111) ? 32'b0:// lui
               (inst[6:0] == 7'b0010111)?pc:// auipc
                rdata1;     // 其他指令
    always @(*) begin
    case (inst[14:12])  // funct3 区分 branch 类型
        3'b000: branch_taken = zero;              // beq
        3'b001: branch_taken = ~zero;             // bne
        3'b100: branch_taken = negative;          // blt  (有符号)
        3'b101: branch_taken = ~negative;         // bge  (有符号)
        3'b110: branch_taken = carry_out;         // bltu (无符号)
        3'b111: branch_taken = ~carry_out;        // bgeu (无符号)
        default: branch_taken = 0;
    endcase
end
    assign alu_b=alu_src?imm:rdata2;
    assign branch_target=pc+imm;
    assign pc_src=jump | (branch & branch_taken);
    assign pc_plus4 = pc + 4;
    assign wb_data = jump ? pc_plus4:
                 mem_to_reg ? mem_rdata:
                              alu_result;

endmodule   