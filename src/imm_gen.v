module imm_gen (
    input  [31:0] inst,
    output reg [31:0] imm
);
    always @(*) begin
        case (inst[6:0])  // 看 opcode 判断类型
            7'b0010011,  // I: addi ori xori andi slti sltiu
            7'b0000011,  // I: lw
            7'b1100111:  // I: jalr
                imm = {{20{inst[31]}}, inst[31:20]};
//你来补全剩下的 S / B / U / J 四种，写好贴给我
            7'b0100011:  // S: sw
                imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
            7'b1100011:  // B: beq bne blt bge bltu bgeu
                imm = {{20{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0};
            7'b0110111,  // U: lui
            7'b0010111:  // U: auipc
                imm = {inst[31:12], 12'b0};
            7'b1101111:  // J: jal
                imm = {{12{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};
            default:
                imm = 0; // 不合法指令，imm 输出0
        endcase
    end
endmodule   