`timescale 1ns/1ps

module timer_irq_disp_tb;
    reg clk;
    reg rstn;
    reg [4:0] btn_i;
    reg [15:0] sw_i;

    wire [7:0] disp_an_o;
    wire [7:0] disp_seg_o;
    wire [15:0] led_o;

    integer cycle;
    integer disp_writes;
    integer irq_count;
    integer mret_count;

    SoC_top dut(
        .clk(clk),
        .rstn(rstn),
        .btn_i(btn_i),
        .sw_i(sw_i),
        .disp_an_o(disp_an_o),
        .disp_seg_o(disp_seg_o),
        .led_o(led_o)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        force dut.Clk_CPU = clk;
    end

    always @(posedge clk) begin
        if (!rstn) begin
            cycle <= 0;
            disp_writes <= 0;
            irq_count <= 0;
            mret_count <= 0;
        end else begin
            cycle <= cycle + 1;

            if (dut.U1_SCPU.irq_taken) begin
                irq_count <= irq_count + 1;
                $display("IRQ cycle=%0d pc=%08h mtvec=%08h mepc=%08h",
                         cycle, dut.PC_out, dut.U1_SCPU.U_CSR_IRQ.mtvec,
                         dut.U1_SCPU.U_CSR_IRQ.mepc);
            end

            if (dut.U1_SCPU.mret_taken) begin
                mret_count <= mret_count + 1;
                $display("MRET cycle=%0d pc=%08h mret_pc=%08h",
                         cycle, dut.PC_out, dut.U1_SCPU.mret_pc);
            end

            if (dut.mem_w && (dut.Addr_out == 32'hE0000000)) begin
                disp_writes <= disp_writes + 1;
                $display("DISP_WRITE cycle=%0d data=%08h irq_count=%0d mret_count=%0d",
                         cycle, dut.Data_out, irq_count, mret_count);
            end

            if (disp_writes >= 4 && irq_count >= 3 && mret_count >= 3) begin
                $display("TIMER_IRQ_DISP_PASS cycle=%0d disp_writes=%0d irq=%0d mret=%0d led=%04h",
                         cycle, disp_writes, irq_count, mret_count, led_o);
                $finish;
            end

            if (cycle > 200000) begin
                $display("TIMER_IRQ_DISP_TIMEOUT cycle=%0d disp_writes=%0d irq=%0d mret=%0d pc=%08h",
                         cycle, disp_writes, irq_count, mret_count, dut.PC_out);
                $finish;
            end
        end
    end

    initial begin
        $dumpfile("sim/timer_irq_disp.vcd");
        $dumpvars(0, timer_irq_disp_tb);

        rstn = 1'b0;
        btn_i = 5'b10000;
        sw_i = 16'h0000;

        repeat (8) @(posedge clk);
        rstn = 1'b1;
    end
endmodule
