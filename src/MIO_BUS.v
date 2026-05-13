`timescale 1ns/1ps

module MIO_BUS(
    input         clk,
    input         rst,
    input  [3:0]  BTN,
    input  [7:0]  SW,
    input         mem_w,
    input  [31:0] Cpu_data2bus,
    input  [31:0] addr_bus,
    input  [31:0] ram_data_out,
    input  [15:0] led_out,
    input  [31:0] counter_out,
    input         counter0_out,
    input         counter1_out,
    input         counter2_out,
    output [31:0] Cpu_data4bus,
    output [31:0] ram_data_in,
    output [9:0]  ram_addr,
    output        data_ram_we,
    output        GPIOf0000000_w,
    output        GPIOe0000000_we,
    output        counter_we,
    output [31:0] Peripheral_in
);
// data_ram_we     = mem_w 且 地址高位全0（RAM区域）
// GPIOf0000000_w  = mem_w 且 addr == 0x4000_0000
// GPIOe0000000_we = mem_w 且 addr == 0x4000_0010
// counter_we      = mem_w 且 addr == 0x4000_0020
// Peripheral_in   = Cpu_data2bus
// ram_data_in     = Cpu_data2bus
// ram_addr        = addr_bus[9:0]

// Cpu_data4bus：用三目运算符按地址选择返回值
assign Peripheral_in = Cpu_data2bus;    
assign ram_data_in = Cpu_data2bus;
assign ram_addr = addr_bus[9:0];
assign data_ram_we     = mem_w && (addr_bus[31:16] == 16'b0);
assign GPIOf0000000_w  = mem_w && (addr_bus == 32'hE0000000); // LED
assign GPIOe0000000_we = mem_w && (addr_bus == 32'hE0000010); // 数码管
assign counter_we      = mem_w && (addr_bus == 32'hE0000020); // 计数器

assign Cpu_data4bus = (addr_bus[31:16] == 16'b0)     ? ram_data_out      :
                      (addr_bus == 32'hE0000000)      ? {16'b0, led_out}  :
                      (addr_bus == 32'hE0000020)      ? counter_out       :
                      32'b0;
endmodule

