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
#800;
$display("=== 集成测试 ===");
$display("x1 = %0d (expect 10)", u_top.u_regfile.regs[1]);
$display("x2 = %0d (expect 3)",  u_top.u_regfile.regs[2]);
$display("x3 = %0d (expect 13)", u_top.u_regfile.regs[3]);
$display("x4 = %0d (expect 10)", u_top.u_regfile.regs[4]);
$display("x5 = %0d (expect 14)", u_top.u_regfile.regs[5]);
$display("x6 = %0d (expect 13)", u_top.u_regfile.regs[6]);
$display("x7 = %0d (expect 99)", u_top.u_regfile.regs[7]);
$display("x8 = %0d (expect 55)", u_top.u_regfile.regs[8]);
$display("mem[0] = %0d (expect 13)", u_top.u_dmem.mem[0]);
        $finish;
    end
endmodule