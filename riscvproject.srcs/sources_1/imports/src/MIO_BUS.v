`timescale 1ns/1ps

module MIO_BUS(
    input  [4:0]  BTN,
    input  [15:0] SW,
    input         mem_w,
    input  [31:0] Cpu_data2bus,
    input  [31:0] addr_bus,
    input  [31:0] ram_data_out,
    input  [15:0] led_out,

    output reg [31:0] Cpu_data4bus,
    output reg [31:0] ram_data_in,
    output reg [9:0]  ram_addr,
    output reg        GPIOf0000000_we,
    output reg        GPIOe0000000_we,
    output reg [31:0] Peripheral_in
);

    always @(*) begin
        Cpu_data4bus = 32'b0;
        ram_data_in = 32'b0;
        ram_addr = 10'b0;
        GPIOf0000000_we = 1'b0;
        GPIOe0000000_we = 1'b0;
        Peripheral_in = 32'b0;

        case (addr_bus[31:28])
            4'hF: begin
                Cpu_data4bus = {14'b0, led_out, 2'b00};
                GPIOf0000000_we = mem_w;
                Peripheral_in = Cpu_data2bus;
            end

            4'hE: begin
                Cpu_data4bus = {11'b0, BTN, SW};
                GPIOe0000000_we = mem_w;
                Peripheral_in = Cpu_data2bus;
            end

            default: begin
                Cpu_data4bus = ram_data_out;
                ram_data_in = Cpu_data2bus;
                ram_addr = addr_bus[11:2];
            end
        endcase
    end

endmodule
