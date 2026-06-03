`timescale 1ns/1ps

module button_irq_source(
    input        clk,
    input        reset,
    input  [4:0] btn_in,
    input  [4:0] btn_mask,
    input  [4:0] btn_clear,
    output       btn_irq,
    output [4:0] btn_pending
);

    reg [4:0] btn_d0;
    reg [4:0] btn_d1;
    reg [4:0] pending;

    wire [4:0] btn_rise;

    assign btn_rise = btn_d0 & ~btn_d1;
    assign btn_pending = pending;
    assign btn_irq = |pending;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            btn_d0 <= 5'b0;
            btn_d1 <= 5'b0;
            pending <= 5'b0;
        end else begin
            btn_d0 <= btn_in;
            btn_d1 <= btn_d0;
            pending <= (pending | (btn_rise & btn_mask)) & ~btn_clear;
        end
    end

endmodule
