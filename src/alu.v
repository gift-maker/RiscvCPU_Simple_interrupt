`timescale 1ns/1ps

module alu (
    input  [31:0] a, b,
    input  [3:0]  ctrl,
    output reg [31:0] result,
    output        zero    ,    // result == 0 时为1，branch 用
    output  negative,    //有符号比较用
    output  carry_out    //无符号溢出 bltu/bgeu 用

);
    assign zero = (result == 0);
    assign negative = result[31];
    assign carry_out = (ctrl == 4'b0001) ? (a < b) : 1'b0;// a < b (无符号) 等价于 a - b 产生借位
//AND / OR / XOR / SLL / SRL / SRA / SLT / SLTU
    always @(*) begin
        case (ctrl)
            4'b0000: result = a + b;           // ADD
            4'b0001: result = a - b;           // SUB
            4'b0010: result = a & b;           // AND
            4'b0011: result = a | b;           // OR
            4'b0100: result = a ^ b;           // XOR
            4'b0101: result = a << b[4:0];    // SLL，shamt 只用低5位
            4'b0110: result = a >> b[4:0];    // SRL，逻辑右移
            4'b0111: result = $signed(a) >>> b[4:0]; // SRA，算术右移
            4'b1000: result = ($signed(a) < $signed(b)) ? 1 : 0; // SLT
            4'b1001: result = (a < b) ? 1 : 0; // SLTU
            default: result = 0;
        endcase
    end
endmodule   