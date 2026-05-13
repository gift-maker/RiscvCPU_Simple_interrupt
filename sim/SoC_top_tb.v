`timescale 1ns/1ps

module SoC_top_tb;
    reg clk;
    reg rstn;
    reg [4:0] btn_i;
    reg [15:0] sw_i;
    integer i;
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

    always @(posedge clk) begin
        if (rstn && dut.u_cpu.MEM_WB_reg_write && (dut.u_cpu.MEM_WB_rd >= 5'd5) && (dut.u_cpu.MEM_WB_rd <= 5'd8)) begin
            $display("WB t=%0t rd=%0d data=%08h mem_to_reg=%b jump=%b alu=%08h mem=%08h pc4=%08h",
                     $time, dut.u_cpu.MEM_WB_rd, dut.u_cpu.wb_data, dut.u_cpu.MEM_WB_mem_to_reg,
                     dut.u_cpu.MEM_WB_jump, dut.u_cpu.MEM_WB_alu_result, dut.u_cpu.MEM_WB_mem_rdata,
                     dut.u_cpu.MEM_WB_pc_plus4);
        end
    end

    always @(posedge clk) begin
        if (rstn && dut.u_cpu.MEM_WB_reg_write && (dut.u_cpu.MEM_WB_rd >= 5'd24) && (dut.u_cpu.MEM_WB_rd <= 5'd27)) begin
            $display("WBx t=%0t rd=%0d data=%08h mem_to_reg=%b jump=%b alu=%08h mem=%08h pc4=%08h",
                     $time, dut.u_cpu.MEM_WB_rd, dut.u_cpu.wb_data, dut.u_cpu.MEM_WB_mem_to_reg,
                     dut.u_cpu.MEM_WB_jump, dut.u_cpu.MEM_WB_alu_result, dut.u_cpu.MEM_WB_mem_rdata,
                     dut.u_cpu.MEM_WB_pc_plus4);
        end
    end

    always @(posedge clk) begin
        if (rstn && dut.u_cpu.MEM_WB_reg_write && (dut.u_cpu.MEM_WB_rd >= 5'd20) && (dut.u_cpu.MEM_WB_rd <= 5'd21)) begin
            $display("WB20_21 t=%0t rd=%0d data=%08h mem_to_reg=%b jump=%b alu=%08h pc4=%08h ifid_pc=%08h idex_pc=%08h inst=%08h",
                     $time, dut.u_cpu.MEM_WB_rd, dut.u_cpu.wb_data, dut.u_cpu.MEM_WB_mem_to_reg,
                     dut.u_cpu.MEM_WB_jump, dut.u_cpu.MEM_WB_alu_result, dut.u_cpu.MEM_WB_pc_plus4,
                     dut.u_cpu.IF_ID_pc, dut.u_cpu.ID_EX_pc, dut.u_cpu.IF_ID_inst);
        end
    end

    always @(posedge clk) begin
        if (rstn && ((dut.PC_out >= 32'h00000054) && (dut.PC_out <= 32'h00000060) || (dut.PC_out >= 32'h00000090) && (dut.PC_out <= 32'h000000a8))) begin
            $display("PL t=%0t pc=%08h ifid_pc=%08h ifid_inst=%08h idex_pc=%08h idex_rd=%0d idex_memr=%b stall=%b busy=%b flush=%b",
                     $time, dut.PC_out, dut.u_cpu.IF_ID_pc, dut.u_cpu.IF_ID_inst,
                     dut.u_cpu.ID_EX_pc, dut.u_cpu.ID_EX_rd, dut.u_cpu.ID_EX_mem_read,
                     dut.u_cpu.stall_all, dut.u_cpu.mem_busy, dut.u_cpu.ex_pc_src);
        end
    end

    always @(posedge clk) begin
        if (rstn && (dut.PC_out >= 32'h000000e0) && (dut.PC_out <= 32'h00000218)) begin
            $display("END t=%0t pc=%08h ifid_pc=%08h ifid_inst=%08h idex_pc=%08h idex_jump=%b idex_branch=%b ex_pc_src=%b stall=%b busy=%b ex_target=%08h wb_jump=%b wb_rd=%0d wb_data=%08h",
                     $time, dut.PC_out, dut.u_cpu.IF_ID_pc, dut.u_cpu.IF_ID_inst,
                     dut.u_cpu.ID_EX_pc, dut.u_cpu.ID_EX_jump, dut.u_cpu.ID_EX_branch,
                     dut.u_cpu.ex_pc_src, dut.u_cpu.stall_all, dut.u_cpu.mem_busy,
                     dut.u_cpu.ex_branch_target, dut.u_cpu.MEM_WB_jump, dut.u_cpu.MEM_WB_rd, dut.u_cpu.wb_data);
        end
    end

    always @(posedge clk) begin
        if (rstn && dut.mem_w) begin
            $display("MEM t=%0t addr=%08h data=%08h funct3=%b we=%b ready=%b",
                     $time, dut.Addr_out, dut.Data_out, dut.mem_funct3, dut.mem_w, dut.MIO_ready);
        end
    end

    always @(posedge clk) begin
        if (rstn && dut.u_cpu.MEM_WB_mem_to_reg) begin
            $display("LOAD t=%0t addr=%08h din=%08h rd=%0d ready=%b",
                     $time, dut.Addr_out, dut.Data_in, dut.u_cpu.MEM_WB_rd, dut.MIO_ready);
        end
    end

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        rstn = 1'b0;
        btn_i = 5'b10000;
        sw_i = 16'h8000;
        #30;
        rstn = 1'b1;
        repeat (220) begin
            @(posedge clk);
            $display("t=%0t rstn=%b pc=%08h disp=%08h an=%b seg=%b", $time, rstn, dut.PC_out, dut.disp_num, disp_an_o, disp_seg_o);
        end
        for (i = 0; i < 32; i = i + 1) begin
            $write("x%0d=%08h ", i, dut.u_cpu.u_regfile.regs[i]);
            if ((i % 4) == 3) begin
                $write("\n");
            end
        end
        $finish;
    end
endmodule
