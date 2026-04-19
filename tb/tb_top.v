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
       #300;
$display("=== 寄存器验证 ===");
$display("x1  = %0d (expect 5)",  u_top.u_regfile.regs[1]);
$display("x2  = %0d (expect 3)",  u_top.u_regfile.regs[2]);
$display("x3  = %0d (expect 8)",  u_top.u_regfile.regs[3]);
$display("x4  = %0d (expect 2)",  u_top.u_regfile.regs[4]);
$display("x5  = %0d (expect 1)",  u_top.u_regfile.regs[5]);
$display("x6  = %0d (expect 7)",  u_top.u_regfile.regs[6]);
$display("x7  = %0d (expect 6)",  u_top.u_regfile.regs[7]);
$display("x8  = %0d (expect 40)", u_top.u_regfile.regs[8]);
$display("x9  = %0d (expect 0)",  u_top.u_regfile.regs[9]); 
$display("x10 = %0d (expect 1)",  u_top.u_regfile.regs[10]);
$display("x11 = %0d (expect 8)",  u_top.u_regfile.regs[11]);
$display("x12 = %0d (expect 4096)",u_top.u_regfile.regs[12]);
$display("mem[0] = %0d (expect 8)",u_top.u_dmem.mem[0]);
        $finish;
    end
endmodule