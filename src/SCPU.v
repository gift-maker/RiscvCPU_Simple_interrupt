module SCPU(
    input         clk,
    input         reset,
    input         MIO_ready,    // 暂时不用，接1
    input  [31:0] inst_in,      // 指令从外部ROM来
    input  [31:0] Data_in,      // 数据从MIO_BUS来
    output        mem_w,        // 写使能，送给MIO_BUS
    output [31:0] PC_out,       // 送给IMEM取指
    output [31:0] Addr_out,     // 数据地址，送给MIO_BUS
    output [31:0] Data_out,     // 写数据，送给MIO_BUS
    output        CPU_MIO,      // 暂时不用，接0
    input         INT           // 中断，暂时不用
);
    wire [31:0] pc;
    wire [31:0] inst;
    wire [31:0] rdata1, rdata2;
    wire [31:0] imm;
    wire [31:0] alu_result;
    wire [31:0] mem_rdata;
    wire [31:0] wb_data;
    wire        zero, negative, carry_out;
    wire [3:0]  alu_ctrl_out;
    wire [31:0] pc_plus4;

    // 控制信号（ID级）
    wire reg_write, mem_read, mem_write;
    wire mem_to_reg, alu_src, branch, jump;
    wire [1:0] alu_op;

    // EX级信号
    wire [31:0] ex_alu_a, ex_alu_b;
    wire [31:0] ex_branch_target;
    wire        ex_pc_src;
    reg         branch_taken;

    //前递信号
    wire [1:0] forwardA, forwardB;

    //转发mux
    wire [31:0] fwd_a, fwd_b;
    //阻塞信号
    wire stall;
    //流水线寄存器
    // IF/ID
    reg [31:0] IF_ID_pc;
    reg [31:0] IF_ID_inst;

    // ID/EX
    reg [31:0] ID_EX_pc;
    reg [31:0] ID_EX_rdata1;
    reg [31:0] ID_EX_rdata2;
    reg [31:0] ID_EX_imm;
    reg [4:0]  ID_EX_rs1, ID_EX_rs2, ID_EX_rd;
    reg        ID_EX_reg_write, ID_EX_mem_read;
    reg        ID_EX_mem_write, ID_EX_mem_to_reg;
    reg        ID_EX_alu_src, ID_EX_branch, ID_EX_jump;
    reg [1:0]  ID_EX_alu_op;
    reg [2:0]  ID_EX_funct3;
    reg        ID_EX_funct7_5;
    reg [6:0]  ID_EX_inst_op;

    // EX/MEM
    reg [31:0] EX_MEM_alu_result;
    reg [31:0] EX_MEM_rdata2;
    reg [4:0]  EX_MEM_rd;
    reg [31:0] EX_MEM_pc_plus4;
    reg        EX_MEM_reg_write, EX_MEM_mem_read;
    reg        EX_MEM_mem_write, EX_MEM_mem_to_reg;
    reg        EX_MEM_jump;

    // MEM/WB
    reg [31:0] MEM_WB_alu_result;
    reg [31:0] MEM_WB_mem_rdata;
    reg [4:0]  MEM_WB_rd;
    reg [31:0] MEM_WB_pc_plus4;
    reg        MEM_WB_reg_write, MEM_WB_mem_to_reg;
    reg        MEM_WB_jump;

    //模块实例化

    // IF级
    pc_reg u_pc (
        .clk(clk), .rst(reset),
        .stall(stall),
        .flush(ex_pc_src),
        .flush_addr(ex_branch_target),
        .pc(pc)
    );
    // ID级：读 IF_ID 寄存器
    ctrl u_ctrl (
        .opcode(IF_ID_inst[6:0]),
        .reg_write(reg_write), .mem_read(mem_read),
        .mem_write(mem_write), .mem_to_reg(mem_to_reg),
        .alu_src(alu_src),     .alu_op(alu_op),
        .branch(branch),       .jump(jump)
    );

    regfile u_regfile (
        .clk(clk),
        .we(MEM_WB_reg_write),          // 写口：MEM/WB级
        .rs1(IF_ID_inst[19:15]),        // 读口：ID级
        .rs2(IF_ID_inst[24:20]),
        .rd(MEM_WB_rd),
        .wdata(wb_data),
        .rdata1(rdata1), .rdata2(rdata2)
    );


    // EX级：读 ID_EX 寄存器
    alu_ctrl u_alu_ctrl (
        .aluop(ID_EX_alu_op),
        .funct3(ID_EX_funct3),
        .funct7_5(ID_EX_funct7_5),
        .alu_ctrl_out(alu_ctrl_out)
    );

    alu u_alu (
        .a(ex_alu_a),
        .b(ex_alu_b),
        .ctrl(alu_ctrl_out),
        .result(alu_result),
        .zero(zero),
        .negative(negative),
        .carry_out(carry_out)
    );
    imm_gen u_imm_gen (
    .inst(IF_ID_inst),
    .imm(imm)
    );
    // MEM级：读 EX_MEM 寄存器
    // 前递单元实例化
    forwarding_unit u_fwd (
    .id_ex_rs1      (ID_EX_rs1),
    .id_ex_rs2      (ID_EX_rs2),
    .ex_mem_rd      (EX_MEM_rd),
    .ex_mem_reg_write(EX_MEM_reg_write),
    .mem_wb_rd      (MEM_WB_rd),
    .mem_wb_reg_write(MEM_WB_reg_write),
    .forwardA       (forwardA),
    .forwardB       (forwardB)
    );
    hazard_detection u_hzd (
    .id_ex_mem_read(ID_EX_mem_read),
    .id_ex_rd      (ID_EX_rd),
    .if_id_rs1     (IF_ID_inst[19:15]),
    .if_id_rs2     (IF_ID_inst[24:20]),
    .stall         (stall)
    );



    //流水线寄存器锁存逻辑

    // IF/ID
    always @(posedge clk or posedge reset) begin
        if (reset||ex_pc_src) begin// flush 清0
            IF_ID_pc   <= 0;
            IF_ID_inst <= 0;
        end else if (stall) begin  //什么都不写，保持原值
        end else begin
            IF_ID_pc   <= pc;
            IF_ID_inst <= inst;
        end
    end

    // ID/EX
    always @(posedge clk or posedge reset) begin
        if (reset||stall||ex_pc_src) begin//如果复位或阻塞或flush，ID/EX 寄存器都清零（NOP）    
            ID_EX_pc         <= 0;
            ID_EX_rdata1     <= 0;
            ID_EX_rdata2     <= 0;
            ID_EX_imm        <= 0;
            ID_EX_rs1        <= 0;
            ID_EX_rs2        <= 0;
            ID_EX_rd         <= 0;
            ID_EX_reg_write  <= 0;
            ID_EX_mem_read   <= 0;
            ID_EX_mem_write  <= 0;
            ID_EX_mem_to_reg <= 0;
            ID_EX_alu_src    <= 0;
            ID_EX_branch     <= 0;
            ID_EX_jump       <= 0;
            ID_EX_alu_op     <= 0;
            ID_EX_funct3     <= 0;
            ID_EX_funct7_5   <= 0;
            ID_EX_inst_op    <= 0;
        end else begin
            ID_EX_pc         <= IF_ID_pc;
            ID_EX_rdata1     <= rdata1;
            ID_EX_rdata2     <= rdata2;
            ID_EX_imm        <= imm;
            ID_EX_rs1        <= IF_ID_inst[19:15];
            ID_EX_rs2        <= IF_ID_inst[24:20];
            ID_EX_rd         <= IF_ID_inst[11:7];
            ID_EX_reg_write  <= reg_write;
            ID_EX_mem_read   <= mem_read;
            ID_EX_mem_write  <= mem_write;
            ID_EX_mem_to_reg <= mem_to_reg;
            ID_EX_alu_src    <= alu_src;
            ID_EX_branch     <= branch;
            ID_EX_jump       <= jump;
            ID_EX_alu_op     <= alu_op;
            ID_EX_funct3     <= IF_ID_inst[14:12];
            ID_EX_funct7_5   <= IF_ID_inst[30];
            ID_EX_inst_op    <= IF_ID_inst[6:0];
        end
    end

    // EX/MEM
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            EX_MEM_alu_result <= 0;
            EX_MEM_rdata2     <= 0;
            EX_MEM_rd         <= 0;
            EX_MEM_pc_plus4   <= 0;
            EX_MEM_reg_write  <= 0;
            EX_MEM_mem_read   <= 0;
            EX_MEM_mem_write  <= 0;
            EX_MEM_mem_to_reg <= 0;
            EX_MEM_jump       <= 0;
        end else begin
            EX_MEM_alu_result <= alu_result;
            EX_MEM_rdata2     <= fwd_b; //转发后的 rdata2 写入 EX/MEM 寄存器
            EX_MEM_rd         <= ID_EX_rd;
            EX_MEM_pc_plus4   <= ID_EX_pc + 4;
            EX_MEM_reg_write  <= ID_EX_reg_write;
            EX_MEM_mem_read   <= ID_EX_mem_read;
            EX_MEM_mem_write  <= ID_EX_mem_write;
            EX_MEM_mem_to_reg <= ID_EX_mem_to_reg;
            EX_MEM_jump       <= ID_EX_jump;
        end
    end

    // MEM/WB
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            MEM_WB_alu_result <= 0;
            MEM_WB_mem_rdata  <= 0;
            MEM_WB_rd         <= 0;
            MEM_WB_pc_plus4   <= 0;
            MEM_WB_reg_write  <= 0;
            MEM_WB_mem_to_reg <= 0;
            MEM_WB_jump       <= 0;
        end else begin
            MEM_WB_alu_result <= EX_MEM_alu_result;
            MEM_WB_mem_rdata  <= mem_rdata;         // 直接来自 dmem 输出
            MEM_WB_rd         <= EX_MEM_rd;
            MEM_WB_pc_plus4   <= EX_MEM_pc_plus4;
            MEM_WB_reg_write  <= EX_MEM_reg_write;
            MEM_WB_mem_to_reg <= EX_MEM_mem_to_reg;
            MEM_WB_jump       <= EX_MEM_jump;
        end
    end
    assign PC_out   = pc;
    assign Addr_out = EX_MEM_alu_result;
    assign Data_out = EX_MEM_rdata2;
    assign mem_w    = EX_MEM_mem_write;
    assign CPU_MIO  = 0;
    assign inst = inst_in;
    assign mem_rdata = Data_in;
    // 前递逻辑
    assign fwd_a = (forwardA == 2'b10) ? EX_MEM_alu_result :
               (forwardA == 2'b01) ? wb_data            :
                                     ID_EX_rdata1;

    assign fwd_b = (forwardB == 2'b10) ? EX_MEM_alu_result :
               (forwardB == 2'b01) ? wb_data            :
                                     ID_EX_rdata2;
    //EX 级组合逻辑

    assign ex_alu_a = (ID_EX_inst_op == 7'b0110111) ? 32'b0    :
                  (ID_EX_inst_op == 7'b0010111) ? ID_EX_pc :
                                                   fwd_a;
    assign ex_alu_b = ID_EX_alu_src ? ID_EX_imm : fwd_b;
    assign ex_branch_target = ID_EX_pc + ID_EX_imm;
    assign ex_pc_src        = ID_EX_jump | (ID_EX_branch & branch_taken);

    always @(*) begin
        case (ID_EX_funct3)
            3'b000: branch_taken = zero;
            3'b001: branch_taken = ~zero;
            3'b100: branch_taken = negative;
            3'b101: branch_taken = ~negative;
            3'b110: branch_taken = carry_out;
            3'b111: branch_taken = ~carry_out;
            default: branch_taken = 0;
        endcase
    end

    //WB 级组合逻辑
    assign pc_plus4 = pc + 4;
    assign wb_data  = MEM_WB_jump       ? MEM_WB_pc_plus4  :
                      MEM_WB_mem_to_reg ? MEM_WB_mem_rdata :
                                          MEM_WB_alu_result;

endmodule