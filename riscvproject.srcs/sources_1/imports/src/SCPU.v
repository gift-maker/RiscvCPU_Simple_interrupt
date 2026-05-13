`timescale 1ns/1ps

module SCPU(
    input         clk,
    input         reset,
    input         step_en,
    input         MIO_ready,
    input  [4:0]  dbg_reg_addr, // 顶层选择要显示的寄存器号
    input  [31:0] inst_in,      // 指令从外部ROM来
    input  [31:0] Data_in,      // 数据从MIO_BUS来
    output        mem_w,        // 写使能，送给MIO_BUS
    output [2:0]  mem_funct3,   // 访存类型，给 SoC_top 生成字节写掩码
    output [31:0] PC_out,       // 送给IMEM取指
    output [31:0] Addr_out,     // 数据地址，送给MIO_BUS
    output [31:0] Data_out,     // 写数据，送给MIO_BUS
    output [31:0] dbg_reg_data,  // 寄存器调试读数据
    output [31:0] dbg_alu_a,     // EX级 ALU A
    output [31:0] dbg_alu_b,     // EX级 ALU B
    output [31:0] dbg_alu_out,   // EX级 ALU 结果
    output        CPU_MIO,      // 暂时不用，接0
    input         INT           // 中断，暂时不用
);
    wire [31:0] pc;
    wire [31:0] inst;
    wire [31:0] rdata1, rdata2;
    wire [31:0] imm;
    wire [31:0] alu_result;
    wire [31:0] mem_rdata;
    reg  [31:0] mem_rdata_q;
    reg  [1:0]  load_phase;
    reg  [31:0] load_data_buf;
    reg  [31:0] load_rdata;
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
    wire mem_busy;
    wire stall_all;
    wire halt_self_loop;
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
    wire is_jalr = (ID_EX_inst_op == 7'b1100111);

    // EX/MEM
    reg [31:0] EX_MEM_alu_result;
    reg [31:0] EX_MEM_rdata2;
    reg [4:0]  EX_MEM_rd;
    reg [31:0] EX_MEM_pc_plus4;
    reg        EX_MEM_reg_write, EX_MEM_mem_read;
    reg        EX_MEM_mem_write, EX_MEM_mem_to_reg;
    reg        EX_MEM_jump;
    reg [2:0]  EX_MEM_funct3;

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
        .step_en(step_en),
        .stall(stall_all),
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
        .we(MEM_WB_reg_write & step_en), // 写口：MEM/WB级
        .rs1(IF_ID_inst[19:15]),        // 读口：ID级
        .rs2(IF_ID_inst[24:20]),
        .rd(MEM_WB_rd),
        .dbg_addr(dbg_reg_addr),
        .wdata(wb_data),
        .rdata1(rdata1), .rdata2(rdata2),
        .dbg_data(dbg_reg_data)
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

    always @(*) begin
        case (EX_MEM_funct3)
            3'b000: begin // lb
                case (EX_MEM_alu_result[1:0])
                    2'b00: load_rdata = {{24{Data_in[7]}},  Data_in[7:0]};
                    2'b01: load_rdata = {{24{Data_in[15]}}, Data_in[15:8]};
                    2'b10: load_rdata = {{24{Data_in[23]}}, Data_in[23:16]};
                    2'b11: load_rdata = {{24{Data_in[31]}}, Data_in[31:24]};
                endcase
            end
            3'b001: begin // lh
                if (EX_MEM_alu_result[1] == 1'b0) begin
                    load_rdata = {{16{Data_in[15]}}, Data_in[15:0]};
                end else begin
                    load_rdata = {{16{Data_in[31]}}, Data_in[31:16]};
                end
            end
            3'b010: load_rdata = Data_in; // lw
            3'b100: begin // lbu
                case (EX_MEM_alu_result[1:0])
                    2'b00: load_rdata = {24'b0, Data_in[7:0]};
                    2'b01: load_rdata = {24'b0, Data_in[15:8]};
                    2'b10: load_rdata = {24'b0, Data_in[23:16]};
                    2'b11: load_rdata = {24'b0, Data_in[31:24]};
                endcase
            end
            3'b101: begin // lhu
                if (EX_MEM_alu_result[1] == 1'b0) begin
                    load_rdata = {16'b0, Data_in[15:0]};
                end else begin
                    load_rdata = {16'b0, Data_in[31:16]};
                end
            end
            default: load_rdata = Data_in;
        endcase
    end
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

    assign mem_busy = (load_phase != 2'd0) || EX_MEM_mem_read;
    assign halt_self_loop = (inst == 32'h0000006f);
    assign stall_all = stall | mem_busy | halt_self_loop;



    //流水线寄存器锁存逻辑

    // IF/ID
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            IF_ID_pc   <= 0;
            IF_ID_inst <= 0;
        end else if (step_en) begin
            if (ex_pc_src) begin
                IF_ID_pc   <= 0;
                IF_ID_inst <= 0;
            end else if (stall_all) begin  //什么都不写，保持原值
            end else begin
                IF_ID_pc   <= pc;
                IF_ID_inst <= inst;
            end
        end
    end

    // ID/EX
    always @(posedge clk or posedge reset) begin
        if (reset) begin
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
        end else if (step_en) begin
            if (stall_all || ex_pc_src) begin//如果阻塞或flush，ID/EX 寄存器都清零（NOP）    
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
            EX_MEM_funct3     <= 0;
        end else if (step_en) begin
            if ((load_phase == 2'd1) || (load_phase == 2'd2) || (load_phase == 2'd0 && EX_MEM_mem_read)) begin
                EX_MEM_alu_result <= EX_MEM_alu_result;
                EX_MEM_rdata2     <= EX_MEM_rdata2;
                EX_MEM_rd         <= EX_MEM_rd;
                EX_MEM_pc_plus4   <= EX_MEM_pc_plus4;
                EX_MEM_reg_write  <= EX_MEM_reg_write;
                EX_MEM_mem_read   <= EX_MEM_mem_read;
                EX_MEM_mem_write  <= EX_MEM_mem_write;
                EX_MEM_mem_to_reg <= EX_MEM_mem_to_reg;
                EX_MEM_jump       <= EX_MEM_jump;
                EX_MEM_funct3     <= EX_MEM_funct3;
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
                EX_MEM_funct3     <= ID_EX_funct3;
            end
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
        end else if (step_en) begin
            if (load_phase == 2'd3) begin
                MEM_WB_alu_result <= EX_MEM_alu_result;
                MEM_WB_mem_rdata  <= load_data_buf;
                MEM_WB_rd         <= EX_MEM_rd;
                MEM_WB_pc_plus4   <= EX_MEM_pc_plus4;
                MEM_WB_reg_write  <= EX_MEM_reg_write;
                MEM_WB_mem_to_reg <= EX_MEM_mem_to_reg;
                MEM_WB_jump       <= EX_MEM_jump;
            end else if (mem_busy) begin
                MEM_WB_alu_result <= MEM_WB_alu_result;
                MEM_WB_mem_rdata  <= MEM_WB_mem_rdata;
                MEM_WB_rd         <= MEM_WB_rd;
                MEM_WB_pc_plus4   <= MEM_WB_pc_plus4;
                MEM_WB_reg_write  <= MEM_WB_reg_write;
                MEM_WB_mem_to_reg <= MEM_WB_mem_to_reg;
                MEM_WB_jump       <= MEM_WB_jump;
            end else begin
                MEM_WB_alu_result <= EX_MEM_alu_result;
                MEM_WB_mem_rdata  <= mem_rdata_q;       // 同步 RAM 输出打一拍后再写回
                MEM_WB_rd         <= EX_MEM_rd;
                MEM_WB_pc_plus4   <= EX_MEM_pc_plus4;
                MEM_WB_reg_write  <= EX_MEM_reg_write;
                MEM_WB_mem_to_reg <= EX_MEM_mem_to_reg;
                MEM_WB_jump       <= EX_MEM_jump;
            end
        end
    end
    assign PC_out   = pc;
    assign Addr_out = EX_MEM_alu_result;
    assign Data_out = EX_MEM_rdata2;
    assign dbg_alu_a = ex_alu_a;
    assign dbg_alu_b = ex_alu_b;
    assign dbg_alu_out = alu_result;
    assign mem_w    = EX_MEM_mem_write;
    assign mem_funct3 = EX_MEM_funct3;
    assign CPU_MIO  = EX_MEM_mem_read;
    assign inst = inst_in;
    assign mem_rdata = load_rdata;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            mem_rdata_q <= 0;
            load_phase  <= 2'd0;
            load_data_buf <= 0;
        end else if (step_en) begin
            mem_rdata_q <= mem_rdata;
            case (load_phase)
                2'd0: begin
                    if (EX_MEM_mem_read) begin
                        load_phase <= 2'd1;
                    end
                end
                2'd1: begin
                    load_phase <= 2'd2;
                end
                2'd2: begin
                    load_data_buf <= mem_rdata;
                    load_phase <= 2'd3;
                end
                2'd3: begin
                    load_phase <= 2'd0;
                end
                default: begin
                    load_phase <= 2'd0;
                end
            endcase
        end
    end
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
    assign ex_branch_target = is_jalr ? ((fwd_a + ID_EX_imm)&32'hFFFFFFFE) : (ID_EX_pc + ID_EX_imm);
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
