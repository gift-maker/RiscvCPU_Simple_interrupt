`timescale 1ns/1ps

module Multi_8CH32(
    input         clk,
    input         rst,
    input         EN,
    input  [7:0]  point_in,
    input  [7:0]  LES,
    input  [2:0]  Test,
    input  [31:0] data0, data1, data2, data3,
    input  [31:0] data4, data5, data6, data7,
    output [7:0]  point_out,
    output        blink_out,
    output reg [31:0] disp_num
);
    assign point_out = point_in;
    assign blink_out = EN;

    always @(*) begin
        case (Test)
            3'd0: disp_num = data0;
            3'd1: disp_num = data1;
            3'd2: disp_num = data2;
            3'd3: disp_num = data3;
            3'd4: disp_num = data4;
            3'd5: disp_num = data5;
            3'd6: disp_num = data6;
            3'd7: disp_num = data7;
            default: disp_num = data0;
        endcase
    end
endmodule
