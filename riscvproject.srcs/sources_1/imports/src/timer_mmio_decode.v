`timescale 1ns/1ps

module timer_mmio_decode(
    input  [31:0] addr_bus,
    input  [31:0] cpu_data2bus,
    input         mem_w,
    input  [31:0] counter_out,
    input         counter0_out,
    input         counter1_out,
    input         counter2_out,

    output        timer_sel,
    output        timer_rd,
    output reg    counter_we,
    output reg [1:0] counter_ch,
    output [31:0] counter_val,
    output reg [31:0] timer_rdata
);

    localparam TIMER0_RELOAD = 32'hF000_0100;
    localparam TIMER1_RELOAD = 32'hF000_0104;
    localparam TIMER2_RELOAD = 32'hF000_0108;
    localparam TIMER_CTRL    = 32'hF000_010C;

    wire timer0_sel = (addr_bus == TIMER0_RELOAD);
    wire timer1_sel = (addr_bus == TIMER1_RELOAD);
    wire timer2_sel = (addr_bus == TIMER2_RELOAD);
    wire ctrl_sel   = (addr_bus == TIMER_CTRL);

    assign timer_sel = timer0_sel | timer1_sel | timer2_sel | ctrl_sel;
    assign timer_rd  = timer_sel & ~mem_w;
    assign counter_val = cpu_data2bus;

    always @(*) begin
        counter_we = 1'b0;
        counter_ch = 2'b00;

        if (mem_w) begin
            if (timer0_sel) begin
                counter_we = 1'b1;
                counter_ch = 2'b00;
            end else if (timer1_sel) begin
                counter_we = 1'b1;
                counter_ch = 2'b01;
            end else if (timer2_sel) begin
                counter_we = 1'b1;
                counter_ch = 2'b10;
            end else if (ctrl_sel) begin
                counter_we = 1'b1;
                counter_ch = 2'b11;
            end
        end
    end

    always @(*) begin
        case (addr_bus)
            TIMER0_RELOAD: timer_rdata = counter_out;
            TIMER1_RELOAD: timer_rdata = 32'b0;
            TIMER2_RELOAD: timer_rdata = 32'b0;
            TIMER_CTRL:    timer_rdata = {29'b0, counter2_out, counter1_out, counter0_out};
            default:       timer_rdata = 32'b0;
        endcase
    end

endmodule
