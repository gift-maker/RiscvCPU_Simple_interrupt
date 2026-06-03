`timescale 1ns/1ps

module decode_unit(
    input  [31:0] instr,

    output [4:0]  rs1,
    output [4:0]  rs2,
    output [4:0]  rd,
    output reg [31:0] imm,

    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        alu_src,
    output reg [1:0]  alu_a_sel,
    output reg [3:0]  alu_ctrl,
    output reg [1:0]  wb_sel,
    output reg [2:0]  branch_type,
    output reg [1:0]  jump_type,
    output reg [2:0]  dm_ctrl
);

    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b0001;
    localparam ALU_AND  = 4'b0010;
    localparam ALU_OR   = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SLL  = 4'b0101;
    localparam ALU_SRL  = 4'b0110;
    localparam ALU_SRA  = 4'b0111;
    localparam ALU_SLT  = 4'b1000;
    localparam ALU_SLTU = 4'b1001;

    localparam A_RS1  = 2'b00;
    localparam A_PC   = 2'b01;
    localparam A_ZERO = 2'b10;

    localparam WB_ALU = 2'b00;
    localparam WB_MEM = 2'b01;
    localparam WB_PC4 = 2'b10;

    localparam BR_NONE = 3'b000;
    localparam BR_BEQ  = 3'b001;
    localparam BR_BNE  = 3'b010;
    localparam BR_BLT  = 3'b011;
    localparam BR_BGE  = 3'b100;
    localparam BR_BLTU = 3'b101;
    localparam BR_BGEU = 3'b110;

    localparam J_NONE = 2'b00;
    localparam J_JAL  = 2'b01;
    localparam J_JALR = 2'b10;

    localparam DM_WORD   = 3'b000;
    localparam DM_HALF   = 3'b001;
    localparam DM_HALFU  = 3'b010;
    localparam DM_BYTE   = 3'b011;
    localparam DM_BYTEU  = 3'b100;

    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];
    wire       funct7_5 = instr[30];

    assign rs1 = instr[19:15];
    assign rs2 = instr[24:20];
    assign rd  = instr[11:7];

    always @(*) begin
        imm = 32'b0;
        reg_write = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        alu_src = 1'b0;
        alu_a_sel = A_RS1;
        alu_ctrl = ALU_ADD;
        wb_sel = WB_ALU;
        branch_type = BR_NONE;
        jump_type = J_NONE;
        dm_ctrl = DM_WORD;

        case (opcode)
            7'b0110011: begin
                reg_write = 1'b1;
                case (funct3)
                    3'b000: alu_ctrl = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                    default: alu_ctrl = ALU_ADD;
                endcase
            end

            7'b0010011: begin
                imm = {{20{instr[31]}}, instr[31:20]};
                reg_write = 1'b1;
                alu_src = 1'b1;
                case (funct3)
                    3'b000: alu_ctrl = ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                    default: alu_ctrl = ALU_ADD;
                endcase
            end

            7'b0000011: begin
                imm = {{20{instr[31]}}, instr[31:20]};
                reg_write = 1'b1;
                mem_read = 1'b1;
                alu_src = 1'b1;
                wb_sel = WB_MEM;
                case (funct3)
                    3'b000: dm_ctrl = DM_BYTE;
                    3'b001: dm_ctrl = DM_HALF;
                    3'b010: dm_ctrl = DM_WORD;
                    3'b100: dm_ctrl = DM_BYTEU;
                    3'b101: dm_ctrl = DM_HALFU;
                    default: dm_ctrl = DM_WORD;
                endcase
            end

            7'b0100011: begin
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
                mem_write = 1'b1;
                alu_src = 1'b1;
                case (funct3)
                    3'b000: dm_ctrl = DM_BYTE;
                    3'b001: dm_ctrl = DM_HALF;
                    3'b010: dm_ctrl = DM_WORD;
                    default: dm_ctrl = DM_WORD;
                endcase
            end

            7'b1100011: begin
                imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
                case (funct3)
                    3'b000: branch_type = BR_BEQ;
                    3'b001: branch_type = BR_BNE;
                    3'b100: branch_type = BR_BLT;
                    3'b101: branch_type = BR_BGE;
                    3'b110: branch_type = BR_BLTU;
                    3'b111: branch_type = BR_BGEU;
                    default: branch_type = BR_NONE;
                endcase
                alu_ctrl = ALU_SUB;
            end

            7'b1101111: begin
                imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
                reg_write = 1'b1;
                alu_a_sel = A_PC;
                alu_src = 1'b1;
                wb_sel = WB_PC4;
                jump_type = J_JAL;
            end

            7'b1100111: begin
                imm = {{20{instr[31]}}, instr[31:20]};
                reg_write = 1'b1;
                alu_src = 1'b1;
                wb_sel = WB_PC4;
                jump_type = J_JALR;
            end

            7'b0110111: begin
                imm = {instr[31:12], 12'b0};
                reg_write = 1'b1;
                alu_a_sel = A_ZERO;
                alu_src = 1'b1;
            end

            7'b0010111: begin
                imm = {instr[31:12], 12'b0};
                reg_write = 1'b1;
                alu_a_sel = A_PC;
                alu_src = 1'b1;
            end
        endcase
    end

endmodule