`timescale 1ns/1ps

module execute_unit(
    input  [31:0] pc,
    input  [31:0] rd1,
    input  [31:0] rd2,
    input  [31:0] imm,

    input  [1:0]  alu_a_sel,
    input         alu_src,
    input  [3:0]  alu_ctrl,
    input  [2:0]  branch_type,
    input  [1:0]  jump_type,

    output [31:0] alu_result,
    output [31:0] jump_target,
    output        jump_en
);

    localparam A_RS1  = 2'b00;
    localparam A_PC   = 2'b01;
    localparam A_ZERO = 2'b10;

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

    reg [31:0] alu_a;
    wire [31:0] alu_b;
    reg branch_taken;

    always @(*) begin
        case (alu_a_sel)
            A_PC:   alu_a = pc;
            A_ZERO: alu_a = 32'b0;
            default: alu_a = rd1;
        endcase
    end

    assign alu_b = alu_src ? imm : rd2;

    alu U_ALU(
        .a(alu_a),
        .b(alu_b),
        .ctrl(alu_ctrl),
        .result(alu_result),
        .zero(),
        .negative(),
        .carry_out()
    );

    always @(*) begin
        case (branch_type)
            BR_BEQ:  branch_taken = (rd1 == rd2);
            BR_BNE:  branch_taken = (rd1 != rd2);
            BR_BLT:  branch_taken = ($signed(rd1) <  $signed(rd2));
            BR_BGE:  branch_taken = ($signed(rd1) >= $signed(rd2));
            BR_BLTU: branch_taken = (rd1 <  rd2);
            BR_BGEU: branch_taken = (rd1 >= rd2);
            default: branch_taken = 1'b0;
        endcase
    end

    assign jump_target =
        (jump_type == J_JALR) ? ((rd1 + imm) & 32'hffff_fffe) :
                                (pc + imm);

    assign jump_en =
        (jump_type != J_NONE) || branch_taken;

endmodule