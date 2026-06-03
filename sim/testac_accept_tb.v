`timescale 1ns/1ps

module testac_accept_tb;
    reg clk;
    reg rstn;
    reg [4:0] btn_i;
    reg [15:0] sw_i;
    integer cycle;

    wire [7:0] disp_an_o;
    wire [7:0] disp_seg_o;
    wire [15:0] led_o;

    SoC_top dut(
        .clk(clk),
        .rstn(rstn),
        .btn_i(btn_i),
        .sw_i(sw_i),
        .disp_an_o(disp_an_o),
        .disp_seg_o(disp_seg_o),
        .led_o(led_o)
    );

    initial begin
        force dut.cpu_clk = clk;
        force dut.cpu_step = 1'b1;
    end

    initial clk = 1'b0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rstn) begin
            cycle <= cycle + 1;
            if (dut.accept_done) begin
                if (dut.accept_fail) begin
                    $display("AC_FAIL cycle=%0d pc=%08h raw_pc=%08h",
                             cycle, dut.accept_pc, dut.PC_out);
                end else begin
                    $display("AC_PASS cycle=%0d pc=%08h raw_pc=%08h led=%04h",
                             cycle, dut.accept_pc, dut.PC_out, led_o);
                end
                $finish;
            end
        end
    end

    initial begin
        cycle = 0;
        rstn = 1'b0;
        btn_i = 5'b10000;
        sw_i = 16'h8000;
        #30;
        rstn = 1'b1;
        repeat (5000000) @(posedge clk);
        $display("AC_TIMEOUT cycle=%0d pc=%08h", cycle, dut.PC_out);
        $finish;
    end
endmodule
