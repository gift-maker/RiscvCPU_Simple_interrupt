`timescale 1ns/1ps

module timer_irq_bridge(
    input  timer_clk,
    input  cpu_clk,
    input  reset,
    input  timer_raw,
    output timer_irq
);

    reg timer_raw_d;
    reg timer_toggle;
    reg timer_toggle_sync_0;
    reg timer_toggle_sync_1;
    reg timer_toggle_sync_2;

    always @(posedge timer_clk or posedge reset) begin
        if (reset) begin
            timer_raw_d <= 1'b0;
            timer_toggle <= 1'b0;
        end else begin
            timer_raw_d <= timer_raw;
            if (timer_raw & ~timer_raw_d)
                timer_toggle <= ~timer_toggle;
        end
    end

    always @(posedge cpu_clk or posedge reset) begin
        if (reset) begin
            timer_toggle_sync_0 <= 1'b0;
            timer_toggle_sync_1 <= 1'b0;
            timer_toggle_sync_2 <= 1'b0;
        end else begin
            timer_toggle_sync_0 <= timer_toggle;
            timer_toggle_sync_1 <= timer_toggle_sync_0;
            timer_toggle_sync_2 <= timer_toggle_sync_1;
        end
    end

    assign timer_irq = timer_toggle_sync_2 ^ timer_toggle_sync_1;

endmodule
