`timescale 1ns/1ps

`timescale 1ns/1ps

module SSeg7(
    input         clk,
    input         rst,
    input         SW0,        // 文本/图形切换，暂时不用
    input         flash,      // 闪烁，暂时接0
    input  [31:0] Hexs,       // 32位待显示数据
    input  [7:0]  point,      // 小数点
    input  [7:0]  LES,        // 闪烁使能
    output [7:0]  seg_an,     // 位选
    output reg [7:0] seg_sout // 段选
);
reg [14:0] cnt;
reg        cnt14_prev;
reg [2:0]  scan_cnt;
reg [31:0] Hexs_latch;
reg [3:0]  hex_digit;

// 主时钟计数器，只把 cnt[14] 当作扫描节拍参考，不直接当时钟
always @(posedge clk or posedge rst) begin
    if (rst)
        cnt <= 0;
    else
        cnt <= cnt + 1'b1;
end

always @(posedge clk or posedge rst) begin
    if (rst)
        cnt14_prev <= 1'b0;
    else
        cnt14_prev <= cnt[14];
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        scan_cnt   <= 3'd0;
        Hexs_latch <= 32'd0;
    end else if (cnt[14] && !cnt14_prev) begin
        if (scan_cnt == 3'd7) begin
            scan_cnt   <= 3'd0;
            Hexs_latch <= Hexs;
        end else begin
            scan_cnt <= scan_cnt + 1'b1;
        end
    end
end

// 位选：低电平有效，顺序与常见 8 位数码管板级连接一致
assign seg_an = (scan_cnt == 3'd7) ? 8'b01111111 :
                (scan_cnt == 3'd6) ? 8'b10111111 :
                (scan_cnt == 3'd5) ? 8'b11011111 :
                (scan_cnt == 3'd4) ? 8'b11101111 :
                (scan_cnt == 3'd3) ? 8'b11110111 :
                (scan_cnt == 3'd2) ? 8'b11111011 :
                (scan_cnt == 3'd1) ? 8'b11111101 :
                                     8'b11111110;

always @(*) begin
    case (scan_cnt)
        3'd0: hex_digit = Hexs_latch[3:0];
        3'd1: hex_digit = Hexs_latch[7:4];
        3'd2: hex_digit = Hexs_latch[11:8];
        3'd3: hex_digit = Hexs_latch[15:12];
        3'd4: hex_digit = Hexs_latch[19:16];
        3'd5: hex_digit = Hexs_latch[23:20];
        3'd6: hex_digit = Hexs_latch[27:24];
        3'd7: hex_digit = Hexs_latch[31:28];
        default: hex_digit = 4'b0;
    endcase

    case (hex_digit)
        4'h0: seg_sout = 8'hC0;
        4'h1: seg_sout = 8'hF9;
        4'h2: seg_sout = 8'hA4;
        4'h3: seg_sout = 8'hB0;
        4'h4: seg_sout = 8'h99;
        4'h5: seg_sout = 8'h92;
        4'h6: seg_sout = 8'h82;
        4'h7: seg_sout = 8'hF8;
        4'h8: seg_sout = 8'h80;
        4'h9: seg_sout = 8'h90;
        4'hA: seg_sout = 8'h88;
        4'hB: seg_sout = 8'h83;
        4'hC: seg_sout = 8'hC6;
        4'hD: seg_sout = 8'hA1;
        4'hE: seg_sout = 8'h86;
        4'hF: seg_sout = 8'h8E;
        default: seg_sout = 8'hFF;
    endcase
end
endmodule

