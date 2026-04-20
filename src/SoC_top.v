module SoC_top(
    input         clk,        // 100MHz 板载时钟
    input         rst,        // BTN3 复位
    input  [3:0]  BTN,        // 4个按钮
    input  [7:0]  SW,         // 8个拨码开关
    output [7:0]  seg_an,     // 数码管位选
    output [7:0]  seg_sout,   // 数码管段选
    output [15:0] led         // LED
);
// CPU ↔ 总线
    wire        mem_w;
    wire [31:0] PC_out, Addr_out, Data_out, Data_in;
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
    wire [7:0]  point_out;
    wire        blink_out;
    // 1. SCPU
    SCPU u_cpu(
        .clk(clk), .reset(rst),
        .MIO_ready(1'b1),
        .inst_in(inst_in),
        .Data_in(Data_in),
        .mem_w(mem_w),
        .PC_out(PC_out),
        .Addr_out(Addr_out),
        .Data_out(Data_out),
        .CPU_MIO(),
        .INT(1'b0)
    );

    // 2. IMEM（Vivado IP核，先用占位）
    // imem_ip u_imem(
    //     .a(PC_out[9:2]), .spo(inst_in)
    // );

    // 3. MIO_BUS
    MIO_BUS u_mio(
        .clk(clk), .rst(rst),
        .BTN(BTN), .SW(SW),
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

    // 4. DMEM（Vivado IP核，先占位）
    // dmem_ip u_dmem( ... );

    // 5. SPIO
    SPIO u_spio(
        .clk(clk), .rst(rst),
        .EN(GPIOf_w),
        .P_Data(Peripheral_in),
        .counter_set(counter_set),
        .LED_out(led_out),
        .led(led),
        .GPIOf0()
    );

    // 6. SSeg7
    SSeg7 u_sseg7(
        .clk(clk), .rst(rst),
        .SW0(1'b0), .flash(1'b0),
        .Hexs(disp_num),
        .point(point_out),
        .LES({8{blink_out}}),
        .seg_an(seg_an),
        .seg_sout(seg_sout)
    );

    // 7. Counter_x
    Counter_x u_counter(
        .clk(clk),
        .rst(rst),
        .clk0(clk),
        .clk1(clk),
        .clk2(clk),
        .counter_we(counter_we),
        .counter_val(Peripheral_in),
        .counter_ch(counter_set),
        .counter0_OUT(counter0_OUT),
        .counter1_OUT(counter1_OUT),
        .counter2_OUT(counter2_OUT),
        .counter_out(disp_num)
    );

    // 8. Multi_8CH32
    Multi_8CH32 u_multi(
        .clk(clk),
        .rst(rst),
        .EN(1'b1),
        .point_in(8'b0),
        .LES(8'b0),
        .Test(SW[7:5]),
        .data0(PC_out),
        .data1(Addr_out),
        .data2(Data_out),
        .data3(counter_out),
        .data4(32'b0),
        .data5(32'b0),
        .data6(32'b0),
        .data7(32'b0),
        .point_out(point_out),
        .blink_out(blink_out),
        .disp_num(disp_num)
    );
endmodule