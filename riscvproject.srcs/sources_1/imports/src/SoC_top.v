`timescale 1ns / 1ps

module SoC_top(
    input         clk,
    input         rstn,
    input  [4:0]  btn_i,
    input  [15:0] sw_i,
    output [7:0]  disp_an_o,
    output [7:0]  disp_seg_o,
    output [15:0] led_o
);
    wire [31:0] Addr_out;
    wire [31:0] Data_out;
    wire [31:0] PC_out;
    wire [2:0]  dm_ctrl;
    wire        mem_w;

    wire [31:0] spo;

    wire [31:0] Data_read;
    wire [31:0] Data_write_to_dm;
    wire [3:0]  wea_mem;

    wire [31:0] douta;

    wire        GPIOe0000000_we;
    wire        GPIOf0000000_we;
    wire [31:0] Peripheral_in;
    wire [9:0]  ram_addr;
    wire [31:0] ram_data_in;

    wire [31:0] Disp_num;
    wire [7:0]  LE_out;
    wire [7:0]  point_out;

    wire [15:0] LED_out;

    wire        Clk_CPU;
    wire [31:0] clkdiv;

    wire        counter0_OUT;
    wire        counter1_OUT;
    wire        counter2_OUT;

    wire [4:0]  BTN_out;
    wire [15:0] SW_out;
//中断处理信号
  //定时器中断
    wire        timer_irq;
    wire [31:0] counter_out;
    wire        timer_sel;
    wire        timer_rd;
    wire        timer_counter_we;    
    wire [1:0]  timer_counter_ch;
    wire [31:0] timer_counter_val;
    wire [31:0] timer_rdata;
    wire [31:0] Cpu_data4bus_mio;
    wire [31:0] Cpu_data4bus;
    
  //按键中断(外部中断)
    wire        button_irq;
    wire [4:0]  button_pending;
    wire [4:0]  button_mask;
    wire [4:0]  button_clear;
    
    wire        button_mmio_sel;
    wire        button_mmio_rd;
    wire [31:0] button_rdata;
    
    wire [11:0] irq_pending;

  //内部（软件）中断
    
    wire        software_irq;
    wire        sw_mmio_sel;
    wire        sw_mmio_rd;
    wire [31:0] sw_rdata;

    assign Cpu_data4bus =
    timer_rd        ? timer_rdata :
    button_mmio_rd  ? button_rdata :
    sw_mmio_rd      ? sw_rdata :
                      Cpu_data4bus_mio;
    
//定时中断处理
    timer_irq_bridge U_TIMER_IRQ_BRIDGE(
        .timer_clk(clkdiv[6]),
        .cpu_clk(Clk_CPU),
        .reset(~rstn),
        .timer_raw(counter0_OUT),
        .timer_irq(timer_irq)
    );
    timer_mmio_decode U_TIMER_MMIO(
        .addr_bus(Addr_out),
        .cpu_data2bus(Data_out),
        .mem_w(mem_w),
        .counter_out(counter_out),
        .counter0_out(counter0_OUT),
        .counter1_out(counter1_OUT),
        .counter2_out(counter2_OUT),
        .timer_sel(timer_sel),
        .timer_rd(timer_rd),
        .counter_we(timer_counter_we),
        .counter_ch(timer_counter_ch),
        .counter_val(timer_counter_val),
        .timer_rdata(timer_rdata)
    );
//按键中断实例
    button_mmio_decode U_BUTTON_MMIO(
        .clk(~Clk_CPU),
        .reset(~rstn),
        .addr_bus(Addr_out),
        .cpu_data2bus(Data_out),
        .mem_w(mem_w),
        .btn_pending(button_pending),
        .btn_mmio_sel(button_mmio_sel),
        .btn_mmio_rd(button_mmio_rd),
        .btn_mask(button_mask),
        .btn_clear(button_clear),
        .btn_rdata(button_rdata)
    );

    button_irq_source U_BUTTON_IRQ_SOURCE(
        .clk(~Clk_CPU),
        .reset(~rstn),
        .btn_in(BTN_out),
        .btn_mask(button_mask),
        .btn_clear(button_clear),
        .btn_irq(button_irq),
        .btn_pending(button_pending)
    );
   //内部中断实例
    software_irq_mmio U_SOFTWARE_IRQ_MMIO(
    .clk(~Clk_CPU),
    .reset(~rstn),
    .addr_bus(Addr_out),
    .cpu_data2bus(Data_out),
    .mem_w(mem_w),
    .software_irq(software_irq),
    .sw_mmio_sel(sw_mmio_sel),
    .sw_mmio_rd(sw_mmio_rd),
    .sw_rdata(sw_rdata)
    );
   
    irq_sources U_IRQ_SOURCES(
        .software_irq(software_irq),
        .timer_irq(timer_irq),
        .button_irq(button_irq),
        .irq_pending(irq_pending)
    );
    SCPU U1_SCPU(
        .Data_in(Data_read),
        .irq_pending(irq_pending),     //中断处理接入经过time_irq处理过的信号，之后改成接入中断向量
        .clk(Clk_CPU),
        .inst_in(spo),
        .reset(~rstn),
        .Addr_out(Addr_out),
        .Data_out(Data_out),
        .PC_out(PC_out),
        .dm_ctrl(dm_ctrl),
        .mem_w(mem_w)
    );

    ROM_D U2_ROM_D(
        .a(PC_out[11:2]),
        .spo(spo)
    );

    dm_control U3_dm_control(
        .Addr_in(Addr_out),
        .Data_read_from_dm(Cpu_data4bus),
        .Data_write(ram_data_in),
        .dm_ctrl(dm_ctrl),
        .mem_w(mem_w),
        .Data_read(Data_read),
        .Data_write_to_dm(Data_write_to_dm),
        .wea_mem(wea_mem)
    );
    wire data_ram_access;
    wire [3:0] ram_wea_real;
    assign data_ram_access = (Addr_out[31:28] != 4'hE) && (Addr_out[31:28] != 4'hF);
    assign ram_wea_real = data_ram_access ? wea_mem : 4'b0000;
    RAM_B U4_RAM_B(
        .addra(ram_addr),
        .clka(~clk),
        .dina(Data_write_to_dm),
        .wea(ram_wea_real),
        .douta(douta)
    );

    MIO_BUS U4_MIO_BUS(
        .BTN(BTN_out),
        .Cpu_data2bus(Data_out),
        .SW(SW_out),
        .addr_bus(Addr_out),
        .led_out(LED_out),
        .mem_w(mem_w),
        .ram_data_out(douta[31:0]),
        .Cpu_data4bus(Cpu_data4bus_mio),
        .GPIOe0000000_we(GPIOe0000000_we),
        .GPIOf0000000_we(GPIOf0000000_we),
        .Peripheral_in(Peripheral_in),
        .ram_addr(ram_addr),
        .ram_data_in(ram_data_in)
    );

    Multi_8CH32 U5_Multi_8CH32(
        .clk(~Clk_CPU),
        .rst(~rstn),
        .EN(GPIOe0000000_we),
        .Switch(SW_out[7:5]),
        .point_in({clkdiv[31:0], clkdiv[31:0]}),
        .LES(~64'h00000000),
        .data0(Peripheral_in),
        .data1({1'b0, 1'b0, PC_out[31:2]}),
        .data2(spo),
        .data3(32'h0000),
        .data4(Addr_out),
        .data5(Data_out),
        .data6(Cpu_data4bus),
        .data7(PC_out),
        .point_out(point_out),
        .LE_out(LE_out),
        .Disp_num(Disp_num)
    );

    SSeg7 U6_SSeg7(
        .Hexs(Disp_num),
        .LES(LE_out),
        .SW0(SW_out[0]),
        .clk(clk),
        .flash(clkdiv[10]),
        .point(point_out),
        .rst(~rstn),
        .seg_an(disp_an_o),
        .seg_sout(disp_seg_o)
    );

    SPIO U7_SPIO(
        .EN(GPIOf0000000_we & ~timer_sel & ~button_mmio_sel & ~sw_mmio_sel),
        .P_Data(Peripheral_in),
        .clk(~Clk_CPU),
        .rst(~rstn),
        .LED_out(LED_out),
        .counter_set(),
        .led(led_o)
    );

    clk_div U8_clk_div(
        .SW2(SW_out[2]),
        .clk(clk),
        .rst(~rstn),
        .Clk_CPU(Clk_CPU),
        .clkdiv(clkdiv)
    );

    Counter_x U9_Counter_x(
        .clk(~Clk_CPU),
        .clk0(clkdiv[6]),
        .clk1(clkdiv[9]),
        .clk2(clkdiv[11]),
        .counter_ch(timer_counter_ch),
        .counter_val(timer_counter_val),
        .counter_we(timer_counter_we),
        .counter_out(counter_out),
        .counter0_OUT(counter0_OUT),
        .counter1_OUT(counter1_OUT),
        .counter2_OUT(counter2_OUT),
        .rst(~rstn)
    );

    Enter U10_Enter(
        .clk(clk),
        .BTN(btn_i),
        .SW(sw_i),
        .BTN_out(BTN_out),
        .SW_out(SW_out)
    );

endmodule
