`timescale 1ns/1ps
module tb_top;
    reg clk, rst;

    top u_top(.clk(clk), .rst(rst));

    // 时钟：10ns 周期
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/wave.vcd");
        $dumpvars(0, tb_top);
        rst = 1;
        #12 rst = 0;
#500;
$display("=== 控制冒险 Flush 验证 ===");
$display("x1 = %0d (expect 5)",  u_top.u_regfile.regs[1]);
$display("x2 = %0d (expect 5)",  u_top.u_regfile.regs[2]);
$display("x3 = %0d (expect 1)",  u_top.u_regfile.regs[3]);
$display("x4 = %0d (expect 7)",  u_top.u_regfile.regs[4]);
        $finish;
    end
endmodule