`timescale 1ns/1ps

module SPIO(
    input         clk,
    input         rst,
    input         en,
    input         EN,
    input  [31:0] P_Data,
    output reg [1:0]  counter_set,
    output reg [15:0] LED_out,
    output reg [15:0] led,
    output reg [13:0] GPIOf0
);
// EN=1 时，把 P_Data[15:0] 锁进 LED_out 和 led
// counter_set 和 GPIOf0 暂时接 0

// 用 always @(posedge clk) 写，EN 为写使能
always @(posedge clk) begin
    if (rst) begin
        LED_out <= 16'b0;
        led <= 16'b0;
        counter_set <= 2'b0;
        GPIOf0 <= 14'b0;
    end else if (en) begin
        if (EN) begin
            LED_out <= P_Data[15:0];
            led <= P_Data[15:0];
            counter_set <= 2'b0; // 暂时不使用计数器，保持为0
            GPIOf0 <= 14'b0; // 暂时不使用GPIO，保持为0
        end
    end
end
endmodule