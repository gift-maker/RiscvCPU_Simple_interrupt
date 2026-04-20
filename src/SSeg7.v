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
// 用计数器轮流选通8个数码管（seg_an）
// 每次选通时，从 Hexs 里取对应的4位十六进制数
// 把4位数转成7段编码输出到 seg_sout
reg [19:0] div_cnt;      // 分频计数器
reg [2:0]  scan_cnt;     // 扫描计数器 0~7
reg [3:0]  hex_digit;    // 当前要显示的4位数

// 分频
always @(posedge clk or posedge rst) begin
    if (rst) div_cnt <= 0;
    else     div_cnt <= div_cnt + 1;
end

// 扫描计数
always @(posedge clk or posedge rst) begin
    if (rst) scan_cnt <= 0;
    else if (div_cnt == 0) scan_cnt <= scan_cnt + 1;
end

// 位选：低电平有效
assign seg_an = ~(8'b1 << scan_cnt);
// hex_digit 的取值逻辑（根据 scan_cnt 从 Hexs 里取对应4位）
// 七段译码的 always @(*) case 块（0~F 对应的段码）
// 0 → 8'b1100_0000
// 1 → 8'b1111_1001
// 2 → 8'b1010_0100
// 3 → 8'b1011_0000
// 4 → 8'b1001_1001
// 5 → 8'b1001_0010
// 6 → 8'b1000_0010
// 7 → 8'b1111_1000
// 8 → 8'b1000_0000
// 9 → 8'b1001_0000
// A → 8'b1000_1000
// B → 8'b1000_0011
// C → 8'b1100_0110
// D → 8'b1010_0001
// E → 8'b1000_0110
// F → 8'b1000_1110
always @(*) begin
    case (scan_cnt)
        3'b000: hex_digit = Hexs[3:0];
        3'b001: hex_digit = Hexs[7:4];
        3'b010: hex_digit = Hexs[11:8];
        3'b011: hex_digit = Hexs[15:12];
        3'b100: hex_digit = Hexs[19:16];
        3'b101: hex_digit = Hexs[23:20];
        3'b110: hex_digit = Hexs[27:24];
        3'b111: hex_digit = Hexs[31:28];
        default: hex_digit = 4'b0;// 默认显示0
    endcase

    case (hex_digit)
        4'h0: seg_sout = 8'b1100_0000;
        4'h1: seg_sout = 8'b1111_1001;
        4'h2: seg_sout = 8'b1010_0100;
        4'h3: seg_sout = 8'b1011_0000;
        4'h4: seg_sout = 8'b1001_1001;
        4'h5: seg_sout = 8'b1001_0010;
        4'h6: seg_sout = 8'b1000_0010;
        4'h7: seg_sout = 8'b1111_1000;
        4'h8: seg_sout = 8'b1000_0000;
        4'h9: seg_sout = 8'b1001_0000;
        4'hA: seg_sout = 8'b1000_1000;
        4'hB: seg_sout = 8'b1000_0011;
        4'hC: seg_sout = 8'b1100_0110;
        4'hD: seg_sout = 8'b1010_0001;
        4'hE: seg_sout = 8'b1000_0110;
        4'hF: seg_sout = 8'b1000_1110;
        default: seg_sout = 8'b1111_1111; // 全灭
    endcase
end
endmodule

