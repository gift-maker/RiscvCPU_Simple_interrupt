`timescale 1ns/1ps

module SSeg7(
    input         clk,
    input         rst,
    input         SW0,
    input         flash,
    input  [31:0] Hexs,
    input  [7:0]  point,
    input  [7:0]  LES,
    output [7:0]  seg_an,
    output reg [7:0] seg_sout
);
    reg [14:0] cnt;
    reg        cnt14_prev;
    reg [2:0]  scan_cnt;
    reg [31:0] Hexs_latch;
    reg [3:0]  hex_digit;
    reg [7:0]  hex_seg;
    reg [7:0]  graphic_seg;
    wire       digit_enable;
    wire       point_on;

    always @(posedge clk or posedge rst) begin
        if (rst)
            cnt <= 15'd0;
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

    assign seg_an = (scan_cnt == 3'd7) ? 8'b01111111 :
                    (scan_cnt == 3'd6) ? 8'b10111111 :
                    (scan_cnt == 3'd5) ? 8'b11011111 :
                    (scan_cnt == 3'd4) ? 8'b11101111 :
                    (scan_cnt == 3'd3) ? 8'b11110111 :
                    (scan_cnt == 3'd2) ? 8'b11111011 :
                    (scan_cnt == 3'd1) ? 8'b11111101 :
                                         8'b11111110;

    assign digit_enable = LES[scan_cnt] && !(flash && cnt[14]);
    assign point_on = point[scan_cnt];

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
            default: hex_digit = 4'h0;
        endcase

        case (hex_digit)
            4'h0: hex_seg = 8'hC0;
            4'h1: hex_seg = 8'hF9;
            4'h2: hex_seg = 8'hA4;
            4'h3: hex_seg = 8'hB0;
            4'h4: hex_seg = 8'h99;
            4'h5: hex_seg = 8'h92;
            4'h6: hex_seg = 8'h82;
            4'h7: hex_seg = 8'hF8;
            4'h8: hex_seg = 8'h80;
            4'h9: hex_seg = 8'h90;
            4'hA: hex_seg = 8'h88;
            4'hB: hex_seg = 8'h83;
            4'hC: hex_seg = 8'hC6;
            4'hD: hex_seg = 8'hA1;
            4'hE: hex_seg = 8'h86;
            4'hF: hex_seg = 8'h8E;
            default: hex_seg = 8'hFF;
        endcase

        case (hex_digit[2:0])
            3'd0: graphic_seg = 8'b11111110;
            3'd1: graphic_seg = 8'b11111101;
            3'd2: graphic_seg = 8'b11111011;
            3'd3: graphic_seg = 8'b11110111;
            3'd4: graphic_seg = 8'b11101111;
            3'd5: graphic_seg = 8'b11011111;
            3'd6: graphic_seg = 8'b10111111;
            3'd7: graphic_seg = 8'b01111111;
            default: graphic_seg = 8'hFF;
        endcase

        if (!digit_enable)
            seg_sout = 8'hFF;
        else begin
            seg_sout = SW0 ? graphic_seg : hex_seg;
            seg_sout[7] = ~point_on;
        end
    end
endmodule
