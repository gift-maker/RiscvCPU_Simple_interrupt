`timescale 1ns/1ps

module ctrl (
    input  [6:0] opcode,
    output reg       reg_write,
    output reg       mem_read,
    output reg       mem_write,
    output reg       mem_to_reg,  // 0=ALU结果写回, 1=内存数据写回
    output reg       alu_src,     // 0=rs2, 1=imm
    output reg [1:0] alu_op,
    output reg       branch,
    output reg       jump          // jal/jalr
);
    always @(*) begin
        case (opcode)
            7'b0110011: begin // R型
                reg_write = 1;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0;
                alu_src = 0;
                alu_op = 2'b10; // ALU 根据 funct3/funct7 决定具体操作
                branch = 0;
                jump = 0;
            end
            7'b0010011: begin // I型运算
                reg_write = 1;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0;
                alu_src = 1; // ALU 第二操作数来自立即数
                alu_op = 2'b10; // ALU 根据 funct3 决定具体操作
                branch = 0;
                jump = 0;
            end
            7'b0000011: begin // lw
                reg_write = 1;
                mem_read = 1;
                mem_write = 0;
                mem_to_reg = 1; // 从内存读数据写回寄存器
                alu_src = 1; // ALU 第二操作数来自立即数（地址偏移）
                alu_op = 2'b00; // ALU 执行加法计算地址
                branch = 0;
                jump = 0;
            end
            7'b0100011: begin // sw
                reg_write = 0;
                mem_read = 0;
                mem_write = 1;
                mem_to_reg = 0; // 不写回寄存器
                alu_src = 1; // ALU 第二操作数来自立即数（地址偏移）
                alu_op = 2'b00; // ALU 执行加法计算地址
                branch = 0;
                jump = 0;
            end
            7'b1100011: begin // branch
                reg_write = 0;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0; // 不写回寄存器
                alu_src = 0; // ALU 第二操作数来自 rs2（比较两个寄存器的值）
                alu_op = 2'b01; // ALU 执行减法比较
                branch = 1;
                jump = 0;
            end
            7'b1101111: begin // jal
                reg_write = 1;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0; // 写回 PC+4（下一条指令的地址）
                alu_src = 0; // ALU 第二操作数不重要，可以是 rs2 或 imm，jal 不依赖 ALU 结果
                alu_op = 2'b00; // ALU 操作不重要
                branch = 0;
                jump = 1;
            end
            7'b1100111: begin // jalr
                reg_write = 1;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0; // 写回 PC+4（下一条指令的地址）
                alu_src = 1; // ALU 第二操作数来自立即数（地址偏移）
                alu_op = 2'b00; // ALU 执行加法计算目标地址
                branch = 0;
                jump = 1;
            end
            7'b0110111, // lui
            7'b0010111: begin // auipc
                reg_write = 1;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0; // 写回 ALU 结果（lui 的 ALU 结果是 imm，auipc 的 ALU 结果是 PC+imm）
                alu_src = 1; // ALU 第二操作数来自立即数                                                                                                                                                                                        
                alu_op = 2'b00; // ALU 执行加法（lui 的 ALU 结果是 imm，auipc 的 ALU 结果是 PC+imm）
                branch = 0;
                jump = 0;
            end
            default: begin // 不合法指令，所有控制信号置 0
                reg_write = 0;
                mem_read = 0;
                mem_write = 0;
                mem_to_reg = 0;
                alu_src = 0;        
                alu_op = 2'b00;
                branch = 0;
                jump = 0;
            end
        endcase
    end
endmodule