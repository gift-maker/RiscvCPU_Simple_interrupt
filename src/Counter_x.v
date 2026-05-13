`timescale 1ns/1ps

module Counter_x(
    input         clk,
    input         rst,
    input         en,
    input         clk0,
    input         clk1,
    input         clk2,
    input         counter_we,
    input  [31:0] counter_val,
    input  [1:0]  counter_ch,
    output        counter0_OUT,
    output        counter1_OUT,
    output        counter2_OUT,
    output reg [31:0] counter_out
);
    reg [31:0] cnt0, cnt1, cnt2;

    // 通道0
    always @(posedge clk0 or posedge rst) begin
        if (rst) cnt0 <= 0;
        else if (en) begin
            if (counter_we && counter_ch == 2'b00) cnt0 <= counter_val;
            else if (cnt0 != 0) cnt0 <= cnt0 - 1;
        end
    end

    // 通道1
    always @(posedge clk1 or posedge rst) begin
        if (rst) cnt1 <= 0;
        else if (en) begin
            if (counter_we && counter_ch == 2'b01) cnt1 <= counter_val;
            else if (cnt1 != 0) cnt1 <= cnt1 - 1;
        end
    end

    // 通道2
    always @(posedge clk2 or posedge rst) begin
        if (rst) cnt2 <= 0;
        else if (en) begin
            if (counter_we && counter_ch == 2'b10) cnt2 <= counter_val;
            else if (cnt2 != 0) cnt2 <= cnt2 - 1;
        end
    end

    assign counter0_OUT = (cnt0 == 0);
    assign counter1_OUT = (cnt1 == 0);
    assign counter2_OUT = (cnt2 == 0);

    // 输出选择
    always @(posedge clk) begin
        if (en) begin
            case (counter_ch)
                2'b00:   counter_out <= cnt0;
                2'b01:   counter_out <= cnt1;
                2'b10:   counter_out <= cnt2;
                default: counter_out <= cnt0;
            endcase
        end
    end
endmodule    