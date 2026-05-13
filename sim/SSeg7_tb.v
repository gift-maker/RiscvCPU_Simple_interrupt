`timescale 1ns/1ps

module SSeg7_tb;
    reg clk;
    reg rst;
    reg SW0;
    reg flash;
    reg [31:0] Hexs;
    reg [7:0] point;
    reg [7:0] LES;
    wire [7:0] seg_an;
    wire [7:0] seg_sout;

    SSeg7 dut(
        .clk(clk),
        .rst(rst),
        .SW0(SW0),
        .flash(flash),
        .Hexs(Hexs),
        .point(point),
        .LES(LES),
        .seg_an(seg_an),
        .seg_sout(seg_sout)
    );

    initial clk = 1'b0;
    always #1 clk = ~clk;

    task print_state;
        begin
            $display("t=%0t rst=%b Hexs=%08h latch=%08h scan=%0d cnt14=%b an=%b seg=%02h",
                     $time, rst, Hexs, dut.Hexs_latch, dut.scan_cnt, dut.cnt[14], seg_an, seg_sout);
        end
    endtask

    initial begin
        rst = 1'b1;
        SW0 = 1'b0;
        flash = 1'b0;
        Hexs = 32'h01234567;
        point = 8'h00;
        LES = 8'h00;

        #5;
        rst = 1'b0;

        repeat (10) begin
            @(posedge dut.cnt[14]);
            #1;
            print_state();
        end

        Hexs = 32'h89ABCDEF;

        repeat (10) begin
            @(posedge dut.cnt[14]);
            #1;
            print_state();
        end

        $finish;
    end
endmodule