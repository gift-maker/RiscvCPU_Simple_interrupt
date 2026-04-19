module imem (
    input  [31:0] addr,
    output [31:0] inst
);
    reg [31:0] mem [0:255];  // 256条指令空间

    initial begin
        $readmemh("sim/test.hex", mem);
    end
// assign 语句，用 addr[9:2] 作为下标取指令
    assign inst = mem[addr[9:2]];//因为是字节对齐，所以地址的最低两位总是0，可以忽略
endmodule
