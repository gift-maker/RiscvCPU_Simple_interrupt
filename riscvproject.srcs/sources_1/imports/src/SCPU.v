`timescale 1ns/1ps

module SCPU(
    input         clk,
    input         reset,
    input  [31:0] inst_in,
    input  [31:0] Data_in,
    input  [11:0] irq_pending,//中断向量

    output        mem_w,
    output [31:0] PC_out,
    output [31:0] Addr_out,
    output [31:0] Data_out,
    output [2:0]  dm_ctrl
);

    localparam WB_ALU = 2'b00;
    localparam WB_MEM = 2'b01;
    localparam WB_PC4 = 2'b10;
    localparam WB_CSR = 2'b11;
    // IF
    reg [31:0] pc;
    reg [31:0] if_id_pc;
    reg [31:0] if_id_instr;
//流水线寄存器
    // ID/EX



     //中断寄存器
    reg [31:0] ex_mem_csr_rdata;
    reg [31:0] mem_wb_csr_rdata;
    reg [31:0] id_ex_pc;
    reg [31:0] id_ex_rd1;
    reg [31:0] id_ex_rd2;
    reg [31:0] id_ex_imm;
    reg [4:0]  id_ex_rs1;
    reg [4:0]  id_ex_rs2;
    reg [4:0]  id_ex_rd;
    reg        id_ex_reg_write;
    reg        id_ex_mem_read;
    reg        id_ex_mem_write;
    reg        id_ex_alu_src;
    reg [1:0]  id_ex_alu_a_sel;
    reg [3:0]  id_ex_alu_ctrl;
    reg [1:0]  id_ex_wb_sel;
    reg [2:0]  id_ex_branch_type;
    reg [1:0]  id_ex_jump_type;
    reg [2:0]  id_ex_dm_ctrl;

    // EX/MEM
    reg [31:0] ex_mem_alu_result;
    reg [31:0] ex_mem_store_data;
    reg [31:0] ex_mem_pc4;
    reg [4:0]  ex_mem_rd;
    reg        ex_mem_reg_write;
    reg        ex_mem_mem_read;
    reg        ex_mem_mem_write;
    reg [1:0]  ex_mem_wb_sel;
    reg [2:0]  ex_mem_dm_ctrl;

    // MEM/WB
    reg [31:0] mem_wb_alu_result;
    reg [31:0] mem_wb_mem_data;
    reg [31:0] mem_wb_pc4;
    reg [4:0]  mem_wb_rd;
    reg        mem_wb_reg_write;
    reg [1:0]  mem_wb_wb_sel;

    wire [31:0] next_pc;
    wire        pc_write;
    wire        if_id_write;
    wire        if_id_flush;
    wire        id_ex_flush;

    assign PC_out = pc;
    assign next_pc =
     mret_taken ? mret_pc :
     irq_taken  ? irq_pc  :
     ex_jump_en ? ex_jump_target :
                  pc + 32'd4;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 32'b0;
            if_id_pc <= 32'b0;
            if_id_instr <= 32'b0;
        end else begin
            if (pc_write||redirect)
                pc <= next_pc;

            if (if_id_flush) begin
                if_id_pc <= 32'b0;
                if_id_instr <= 32'b0;
            end else if (if_id_write) begin
                if_id_pc <= pc;
                if_id_instr <= inst_in;
            end
        end
    end

    // ID
    wire [4:0]  id_rs1;
    wire [4:0]  id_rs2;
    wire [4:0]  id_rd;
    wire [31:0] id_imm;
    wire        id_reg_write;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_alu_src;
    wire [1:0]  id_alu_a_sel;
    wire [3:0]  id_alu_ctrl;
    wire [1:0]  id_wb_sel;
    wire [2:0]  id_branch_type;
    wire [1:0]  id_jump_type;
    wire [2:0]  id_dm_ctrl;

    wire [31:0] rf_rd1;
    wire [31:0] rf_rd2;
    wire [31:0] wb_data;


    //中断处理信号
    wire        id_csr_valid;
    wire [1:0]  id_csr_cmd;
    wire        id_csr_imm;
    wire [11:0] id_csr_addr;
    wire [4:0]  id_csr_zimm;
    wire        id_mret;
    reg         id_ex_csr_valid;
    reg  [1:0]  id_ex_csr_cmd;
    reg         id_ex_csr_imm;
    reg  [11:0] id_ex_csr_addr;
    reg  [4:0]  id_ex_csr_zimm;
    reg         id_ex_mret;
    
    wire [31:0] csr_wdata;
    wire [31:0] csr_rdata;
    wire        irq_taken;
    wire [31:0] irq_pc;
    wire        mret_taken;
    wire [31:0] mret_pc;
    wire        redirect;
    wire        irq_enable;
    assign csr_wdata = id_ex_csr_imm ? {27'b0, id_ex_csr_zimm} : ex_rd1;
    assign redirect = ex_jump_en | irq_taken | mret_taken;
    assign irq_enable = (if_id_instr != 32'b0) && ~ex_jump_en;

//中断实例
    csr_irq_unit U_CSR_IRQ(
        .clk(clk),
        .reset(reset),
        .irq_pending(irq_pending),
        .irq_enable(irq_enable),
        .trap_pc(if_id_pc),
        .csr_valid(id_ex_csr_valid),
        .csr_cmd(id_ex_csr_cmd),
        .csr_addr(id_ex_csr_addr),
        .csr_wdata(csr_wdata),
        .csr_rdata(csr_rdata),
        .mret(id_ex_mret),
        .irq_taken(irq_taken),
        .irq_pc(irq_pc),
        .mret_taken(mret_taken),
        .mret_pc(mret_pc)
    );


    system_decode U_SYSTEM_DECODE(
        .instr(if_id_instr),
        .csr_valid(id_csr_valid),
        .csr_cmd(id_csr_cmd),
        .csr_imm(id_csr_imm),
        .csr_addr(id_csr_addr),
        .csr_zimm(id_csr_zimm),
        .mret(id_mret)
    );
    decode_unit U_DECODE(
        .instr(if_id_instr),
        .rs1(id_rs1),
        .rs2(id_rs2),
        .rd(id_rd),
        .imm(id_imm),
        .reg_write(id_reg_write),
        .mem_read(id_mem_read),
        .mem_write(id_mem_write),
        .alu_src(id_alu_src),
        .alu_a_sel(id_alu_a_sel),
        .alu_ctrl(id_alu_ctrl),
        .wb_sel(id_wb_sel),
        .branch_type(id_branch_type),
        .jump_type(id_jump_type),
        .dm_ctrl(id_dm_ctrl)
    );

    regfile U_REGFILE(
      .clk(clk),
      .rst(reset),
      .we(mem_wb_reg_write),
      .rs1(id_rs1),
      .rs2(id_rs2),
      .rd(mem_wb_rd),
      .wdata(wb_data),
      .rdata1(rf_rd1),
      .rdata2(rf_rd2)
    );

    always @(posedge clk or posedge reset) begin
        if (reset || id_ex_flush) begin
            id_ex_pc <= 32'b0;
            id_ex_rd1 <= 32'b0;
            id_ex_rd2 <= 32'b0;
            id_ex_imm <= 32'b0;
            id_ex_rs1 <= 5'b0;
            id_ex_rs2 <= 5'b0;
            id_ex_rd <= 5'b0;
            id_ex_reg_write <= 1'b0;
            id_ex_mem_read <= 1'b0;
            id_ex_mem_write <= 1'b0;
            id_ex_alu_src <= 1'b0;
            id_ex_alu_a_sel <= 2'b0;
            id_ex_alu_ctrl <= 4'b0;
            id_ex_wb_sel <= WB_ALU;
            id_ex_branch_type <= 3'b0;
            id_ex_jump_type <= 2'b0;
            id_ex_dm_ctrl <= 3'b0;
            id_ex_csr_valid <= 1'b0;
            id_ex_csr_cmd   <= 2'b00;
            id_ex_csr_imm   <= 1'b0;
            id_ex_csr_addr  <= 12'b0;
            id_ex_csr_zimm  <= 5'b0;
            id_ex_mret      <= 1'b0;
        end else begin
            id_ex_pc <= if_id_pc;
            id_ex_rd1 <= rf_rd1;
            id_ex_rd2 <= rf_rd2;
            id_ex_imm <= id_imm;
            id_ex_rs1 <= id_rs1;
            id_ex_rs2 <= id_rs2;
            id_ex_rd <= id_rd;
            id_ex_reg_write <= id_csr_valid ? (id_rd != 5'b0) : id_reg_write;
            id_ex_mem_read <= id_mem_read;
            id_ex_mem_write <= id_mem_write;
            id_ex_alu_src <= id_alu_src;
            id_ex_alu_a_sel <= id_alu_a_sel;
            id_ex_alu_ctrl <= id_alu_ctrl;
            id_ex_wb_sel    <= id_csr_valid ? WB_CSR : id_wb_sel;
            id_ex_branch_type <= id_branch_type;
            id_ex_jump_type <= id_jump_type;
            id_ex_dm_ctrl <= id_dm_ctrl;
            id_ex_csr_valid <= id_csr_valid;
            id_ex_csr_cmd   <= id_csr_cmd;
            id_ex_csr_imm   <= id_csr_imm;
            id_ex_csr_addr  <= id_csr_addr;
            id_ex_csr_zimm  <= id_csr_zimm;
            id_ex_mret      <= id_mret;
        end
    end

    // EX
    wire [1:0]  forwardA;
    wire [1:0]  forwardB;
    wire [31:0] ex_mem_forward_data;
    wire [31:0] ex_rd1;
    wire [31:0] ex_rd2;
    wire [31:0] ex_alu_result;
    wire [31:0] ex_jump_target;
    wire        ex_jump_en;
    wire [31:0] ex_pc4;

    assign ex_pc4 = id_ex_pc + 32'd4;
    assign ex_mem_forward_data =
    (ex_mem_wb_sel == WB_PC4) ? ex_mem_pc4 :
    (ex_mem_wb_sel == WB_CSR) ? ex_mem_csr_rdata :
                                ex_mem_alu_result;

    forwarding_unit U_FORWARDING(
        .id_ex_rs1(id_ex_rs1),
        .id_ex_rs2(id_ex_rs2),
        .ex_mem_reg_write(ex_mem_reg_write && (ex_mem_wb_sel != WB_MEM)),
        .ex_mem_rd(ex_mem_rd),
        .mem_wb_reg_write(mem_wb_reg_write),
        .mem_wb_rd(mem_wb_rd),
        .forwardA(forwardA),
        .forwardB(forwardB)
    );

    assign ex_rd1 =
        (forwardA == 2'b10) ? ex_mem_forward_data :
        (forwardA == 2'b01) ? wb_data :
                              id_ex_rd1;

    assign ex_rd2 =
        (forwardB == 2'b10) ? ex_mem_forward_data :
        (forwardB == 2'b01) ? wb_data :
                              id_ex_rd2;

    execute_unit U_EXECUTE(
        .pc(id_ex_pc),
        .rd1(ex_rd1),
        .rd2(ex_rd2),
        .imm(id_ex_imm),
        .alu_a_sel(id_ex_alu_a_sel),
        .alu_src(id_ex_alu_src),
        .alu_ctrl(id_ex_alu_ctrl),
        .branch_type(id_ex_branch_type),
        .jump_type(id_ex_jump_type),
        .alu_result(ex_alu_result),
        .jump_target(ex_jump_target),
        .jump_en(ex_jump_en)
    );

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            ex_mem_alu_result <= 32'b0;
            ex_mem_store_data <= 32'b0;
            ex_mem_pc4 <= 32'b0;
            ex_mem_rd <= 5'b0;
            ex_mem_reg_write <= 1'b0;
            ex_mem_mem_read <= 1'b0;
            ex_mem_mem_write <= 1'b0;
            ex_mem_wb_sel <= WB_ALU;
            ex_mem_dm_ctrl <= 3'b0;
            ex_mem_csr_rdata <= 32'b0;
        end else begin
            ex_mem_alu_result <= ex_alu_result;
            ex_mem_store_data <= ex_rd2;
            ex_mem_pc4 <= ex_pc4;
            ex_mem_rd <= id_ex_rd;
            ex_mem_reg_write <= id_ex_reg_write;
            ex_mem_mem_read <= id_ex_mem_read;
            ex_mem_mem_write <= id_ex_mem_write;
            ex_mem_wb_sel <= id_ex_wb_sel;
            ex_mem_dm_ctrl <= id_ex_dm_ctrl;
            ex_mem_csr_rdata <= csr_rdata;
        end
    end

    // MEM
    assign Addr_out = ex_mem_alu_result;
    assign Data_out = ex_mem_store_data;
    assign mem_w = ex_mem_mem_write;
    assign dm_ctrl = ex_mem_dm_ctrl;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            mem_wb_alu_result <= 32'b0;
            mem_wb_mem_data <= 32'b0;
            mem_wb_pc4 <= 32'b0;
            mem_wb_rd <= 5'b0;
            mem_wb_reg_write <= 1'b0;
            mem_wb_wb_sel <= WB_ALU;
            mem_wb_csr_rdata <= 32'b0;
        end else begin
            mem_wb_alu_result <= ex_mem_alu_result;
            mem_wb_mem_data <= Data_in;
            mem_wb_pc4 <= ex_mem_pc4;
            mem_wb_rd <= ex_mem_rd;
            mem_wb_reg_write <= ex_mem_reg_write;
            mem_wb_wb_sel <= ex_mem_wb_sel;
            mem_wb_csr_rdata <= ex_mem_csr_rdata;
        end
    end

    // WB
   assign wb_data =
    (mem_wb_wb_sel == WB_MEM) ? mem_wb_mem_data :
    (mem_wb_wb_sel == WB_PC4) ? mem_wb_pc4 :
    (mem_wb_wb_sel == WB_CSR) ? mem_wb_csr_rdata :
                                mem_wb_alu_result;

    // Hazard
    hazard_unit U_HAZARD(
        .id_ex_mem_read(id_ex_mem_read),
        .id_ex_rd(id_ex_rd),
        .if_id_rs1(id_rs1),
        .if_id_rs2(id_rs2),
        .jump_en(redirect),
        .pc_write(pc_write),
        .if_id_write(if_id_write),
        .id_ex_flush(id_ex_flush),
        .if_id_flush(if_id_flush)
    );

endmodule
