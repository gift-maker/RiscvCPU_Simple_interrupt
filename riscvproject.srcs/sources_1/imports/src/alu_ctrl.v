`timescale 1ns/1ps

module alu_ctrl (
    input  [1:0]  aluop,
    input  [2:0]  funct3,
    input         funct7_5,   // inst[30]，区分 add/sub，srl/sra
    output reg [3:0] alu_ctrl_out
);
// 4'b0000 ADD    4'b0001 SUB
// 4'b0010 AND    4'b0011 OR     4'b0100 XOR
// 4'b0101 SLL    4'b0110 SRL    4'b0111 SRA
// 4'b1000 SLT    4'b1001 SLTU
    always @(*) begin
        case (aluop)
            2'b00: alu_ctrl_out = 4'b0000; // lw sw addi 默认 add
            2'b01: alu_ctrl_out = 4'b0001; // beq bne 默认 sub
            2'b10: begin // R 型指令，根据 funct3 和 funct7_5 进一步区分
                case (funct3)
                    3'b000: alu_ctrl_out = funct7_5 ? 4'b0001 : 4'b0000; // add/sub
                    3'b111: alu_ctrl_out = 4'b0010; // and
                    3'b110: alu_ctrl_out = 4'b0011; // or
                    3'b100: alu_ctrl_out = 4'b0100; // xor
                    3'b001: alu_ctrl_out = 4'b0101; // sll
                    3'b101: alu_ctrl_out = funct7_5 ? 4'b0111 : 4'b0110; // srl/sra
                    3'b010: alu_ctrl_out = 4'b1000; // slt
                    3'b011: alu_ctrl_out = 4'b1001; // sltu
                    default: alu_ctrl_out = 0;
                endcase
            end
            default: alu_ctrl_out = 0;
        endcase
    end
endmodule