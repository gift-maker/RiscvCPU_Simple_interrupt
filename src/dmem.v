module dmem (
    input         clk,
    input         mem_read,
    input         mem_write,
    input  [31:0] addr,
    input  [31:0] wdata,
    output [31:0] rdata
);
    reg [31:0] mem [0:255];

    assign rdata = mem_read ? mem[addr[9:2]] : 32'b0;  // 读内存时输出数据，未读时输出0

    always @(posedge clk) begin// 写内存只在时钟上升沿进行
        if (mem_write)
            mem[addr[9:2]] <= wdata;
    end
endmodule