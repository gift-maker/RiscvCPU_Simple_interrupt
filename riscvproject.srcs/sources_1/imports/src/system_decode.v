`timescale 1ns/1ps
//中断指令译码模块
module system_decode(
    input  [31:0] instr,

    output        csr_valid,
    output [1:0] csr_cmd,
    output        csr_imm,
    output [11:0] csr_addr,
    output [4:0] csr_zimm,
    output        mret
);

    localparam OPCODE_SYSTEM = 7'b1110011;

    localparam CSR_CMD_NONE  = 2'b00;
    localparam CSR_CMD_WRITE = 2'b01;
    localparam CSR_CMD_SET   = 2'b10;
    localparam CSR_CMD_CLEAR = 2'b11;

    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];

    assign csr_addr = instr[31:20];
    assign csr_zimm = instr[19:15];
    assign csr_imm  = funct3[2];

    assign mret = (instr == 32'h3020_0073);

    assign csr_valid = (opcode == OPCODE_SYSTEM) && (funct3 != 3'b000);

    assign csr_cmd =
        (funct3[1:0] == 2'b01) ? CSR_CMD_WRITE :
        (funct3[1:0] == 2'b10) ? CSR_CMD_SET   :
        (funct3[1:0] == 2'b11) ? CSR_CMD_CLEAR :
                                  CSR_CMD_NONE;

endmodule
