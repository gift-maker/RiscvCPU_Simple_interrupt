`timescale 1ns/1ps

module SoC_top(
    input         clk,
    input         rstn,          
    input  [4:0]  btn_i,          
    input  [15:0] sw_i,            
    output [7:0]  disp_an_o,       
    output [7:0]  disp_seg_o,     
    output [15:0] led_o            
);
// CPU ↔ 总线
    wire        mem_w;
    wire [2:0]  mem_funct3;
    wire [31:0] PC_out, Addr_out, Data_out, Data_in;
    wire        CPU_MIO;
    wire        MIO_ready;
    wire [31:0] cpu_dbg_reg_data;
    wire [31:0] cpu_dbg_alu_a;
    wire [31:0] cpu_dbg_alu_b;
    wire [31:0] cpu_dbg_alu_out;
    wire [31:0] inst_in;

    // 总线 ↔ DMEM
    wire [31:0] ram_data_out, ram_data_in;
    wire [9:0]  ram_addr;
    wire        data_ram_we;

    // 总线 ↔ 外设
    wire        GPIOf_w, GPIOe_we, counter_we;
    wire [31:0] Peripheral_in;

    // SPIO
    wire [15:0] led_out;
    wire [1:0]  counter_set;

    // Counter
    wire [31:0] counter_out;
    wire        counter0_OUT, counter1_OUT, counter2_OUT;

    // Multi_8CH32 ↔ SSeg7
    wire [31:0] disp_num;
    wire [31:0] run_disp_num;
    wire [7:0]  point_out;
    wire        blink_out;
    wire rst;
    reg  [25:0] clk_div_cnt;
    reg         fast_bit_d;
    reg         slow_bit_d;
    wire        cpu_clk;
    wire        cpu_step;
    wire [2:0]  disp_mode;
    wire [1:0]  demo_mode;
    wire [15:0] spio_led;
    wire [15:0] running_led;
    wire [31:0] mem_addr_disp;
    wire [4:0]  dbg_reg_addr;
    assign rst = ~rstn;
    assign disp_mode = sw_i[7:5];
    assign demo_mode = sw_i[4:3];
    assign MIO_ready = 1'b1;
    assign cpu_clk = clk;
    assign dbg_reg_addr = (demo_mode == 2'b10) ? clk_div_cnt[25:21] : {2'b0, sw_i[2:0]};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_div_cnt <= 26'd0;
            fast_bit_d <= 1'b0;
            slow_bit_d <= 1'b0;
        end else begin
            clk_div_cnt <= clk_div_cnt + 1'b1;
            fast_bit_d <= clk_div_cnt[18];
            slow_bit_d <= clk_div_cnt[23];
        end
    end

    assign cpu_step = sw_i[2] ? (clk_div_cnt[18] & ~fast_bit_d) :
                                (clk_div_cnt[23] & ~slow_bit_d);

    assign running_led = (demo_mode == 2'b00) ? (16'h0001 << clk_div_cnt[25:22]) :
                         (demo_mode == 2'b01) ? (16'h0001 << clk_div_cnt[25:22]) :
                         (demo_mode == 2'b10) ? (cpu_dbg_reg_data[15:0] + 16'd1) :
                                                spio_led;

    assign run_disp_num = (demo_mode == 2'b00) ? {16'hCAFE, running_led} :
                          (demo_mode == 2'b01) ? {28'h0000000, clk_div_cnt[25:22]} :
                          (demo_mode == 2'b10) ? (cpu_dbg_reg_data + 32'd1) :
                                                 {16'h0000, spio_led};

    assign mem_addr_disp = {22'd0, ram_addr};
    assign led_o = (disp_mode == 3'b000) ? running_led : spio_led;

    Multi_8CH32 u_multi_8ch32(
        .clk(clk),
        .rst(rst),
        .EN(1'b1),
        .point_in(8'b0),
        .LES(8'hff),
        .Test(disp_mode),
        .data0(run_disp_num),
        .data1(PC_out),
        .data2(inst_in),
        .data3(counter_out),
        .data4(mem_addr_disp),
        .data5(Data_out),
        .data6(Data_in),
        .data7(cpu_dbg_reg_data),
        .point_out(point_out),
        .blink_out(blink_out),
        .disp_num(disp_num)
    );

    wire [3:0] ram_wea;
    wire [3:0] ram_wea_pulse;
    wire [31:0] ram_wdata;

    assign ram_wea = (mem_w && (mem_funct3 == 3'b000)) ? (4'b0001 << Addr_out[1:0]) :
                     (mem_w && (mem_funct3 == 3'b001)) ? (Addr_out[1] ? 4'b1100 : 4'b0011) :
                     (mem_w && (mem_funct3 == 3'b010)) ? 4'b1111 :
                     4'b0000;

    assign ram_wdata = (mem_funct3 == 3'b000) ? ({24'b0, Data_out[7:0]} << (Addr_out[1:0] * 8)) :
                       (mem_funct3 == 3'b001) ? ({16'b0, Data_out[15:0]} << (Addr_out[1] * 16)) :
                                                Data_out;
    assign ram_wea_pulse = cpu_step ? ram_wea : 4'b0000;
    // 1. SCPU
    SCPU u_cpu(
        .clk(cpu_clk), .reset(rst),
        .step_en(cpu_step),
        .MIO_ready(1'b1),
        .dbg_reg_addr(dbg_reg_addr),
        .inst_in(inst_in),
        .Data_in(Data_in),
        .mem_w(mem_w),
        .mem_funct3(mem_funct3),
        .PC_out(PC_out),
        .Addr_out(Addr_out),
        .Data_out(Data_out),
        .dbg_reg_data(cpu_dbg_reg_data),
        .dbg_alu_a(cpu_dbg_alu_a),
        .dbg_alu_b(cpu_dbg_alu_b),
        .dbg_alu_out(cpu_dbg_alu_out),
        .CPU_MIO(CPU_MIO),
        .INT(1'b0)
    );

    ROM_D u_imem(
        .a(PC_out[11:2]),
        .spo(inst_in)
    );

    // 3. MIO_BUS
    MIO_BUS u_mio(
        .clk(cpu_clk), .rst(rst),
        .BTN(btn_i[3:0]), .SW(sw_i[7:0]),
        .mem_w(mem_w),
        .Cpu_data2bus(Data_out),
        .addr_bus(Addr_out),
        .ram_data_out(ram_data_out),
        .led_out(led_out),
        .counter_out(counter_out),
        .counter0_out(counter0_OUT),
        .counter1_out(counter1_OUT),
        .counter2_out(counter2_OUT),
        .Cpu_data4bus(Data_in),
        .ram_data_in(ram_data_in),
        .ram_addr(ram_addr),
        .data_ram_we(data_ram_we),
        .GPIOf0000000_w(GPIOf_w),
        .GPIOe0000000_we(GPIOe_we),
        .counter_we(counter_we),
        .Peripheral_in(Peripheral_in)
    );

    RAM_B u_dmem(
        .clka(cpu_clk),
        .wea(data_ram_we ? ram_wea_pulse : 4'b0000),
        .addra(ram_addr[9:0]),
        .dina(data_ram_we ? ram_wdata : ram_data_in),
        .douta(ram_data_out)
    );

    // 5. SPIO
    SPIO u_spio(
        .clk(cpu_clk), .rst(rst),
        .en(cpu_step),
        .EN(GPIOf_w),
        .P_Data(Peripheral_in),
        .counter_set(counter_set),
        .LED_out(led_out),
        .led(spio_led),
        .GPIOf0()
    );

    // 6. SSeg7
    SSeg7 u_sseg7(
        .clk(clk), .rst(rst),
        .SW0(sw_i[0]), .flash(1'b0),
        .Hexs(disp_num),
        .point(point_out),
        .LES({8{blink_out}}),
        .seg_an(disp_an_o),
        .seg_sout(disp_seg_o)
    );

    // 7. Counter_x
    Counter_x u_counter(
        .clk(cpu_clk),
        .rst(rst),
        .en(cpu_step),
        .clk0(cpu_clk),
        .clk1(cpu_clk),
        .clk2(cpu_clk),
        .counter_we(counter_we),
        .counter_val(Peripheral_in),
        .counter_ch(counter_set),
        .counter0_OUT(counter0_OUT),
        .counter1_OUT(counter1_OUT),
        .counter2_OUT(counter2_OUT),
        .counter_out(counter_out)
    );
endmodule
