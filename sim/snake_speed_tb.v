`timescale 1ns/1ps

module snake_speed_tb;
    reg clk = 0;
    reg rstn = 0;
    reg [4:0] btn_i = 5'b10000;
    reg [15:0] sw_i = 16'hC000;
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

    integer cycle = 0;
    integer writes = 0;
    integer last_write = 0;

    always #5 clk = ~clk;

    initial begin
        #50;
        rstn = 1;
    end

    always @(posedge clk) begin
        if (rstn) begin
            cycle = cycle + 1;
            if (cycle <= 80 || ((cycle % 1000) == 0)) begin
                $display("TRACE cycle=%0d pc=%08h inst=%08h mem_w=%b addr=%08h data=%08h step=%b snake=%b sw=%04h",
                         cycle, dut.PC_out, dut.inst_in, dut.mem_w, dut.Addr_out,
                         dut.Data_out, dut.cpu_step_run, dut.snake_mode, sw_i);
            end
            if (dut.cpu_step_run && dut.GPIOf_w) begin
                writes = writes + 1;
                if (writes <= 6 || (dut.Data_out !== 32'hffff_fffe && dut.Data_out !== 32'h0000_0001)) begin
                    $display("WRITE n=%0d cycle=%0d delta=%0d data=%08h step=%0d",
                             writes, cycle, cycle - last_write, dut.Data_out, dut.cpu_step_run);
                end
                last_write = cycle;
            end
            if (writes >= 6) $finish;
            if (cycle > 5000) begin
                $display("TIMEOUT writes=%0d pc=%08h", writes, dut.PC_out);
                $finish;
            end
        end
    end
endmodule
