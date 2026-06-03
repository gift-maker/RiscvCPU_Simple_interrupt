`timescale 1ns/1ps

module software_irq_mmio(
    input         clk,
    input         reset,
    input  [31:0] addr_bus,
    input  [31:0] cpu_data2bus,
    input         mem_w,

    output        software_irq,
    output        sw_mmio_sel,
    output        sw_mmio_rd,
    output reg [31:0] sw_rdata
);

    localparam SW_IRQ_SET    = 32'hF000_0400;
    localparam SW_IRQ_CLEAR  = 32'hF000_0404;
    localparam SW_IRQ_STATUS = 32'hF000_0408;

    reg software_pending;

    wire set_sel    = (addr_bus == SW_IRQ_SET);
    wire clear_sel  = (addr_bus == SW_IRQ_CLEAR);
    wire status_sel = (addr_bus == SW_IRQ_STATUS);

    assign sw_mmio_sel = set_sel | clear_sel | status_sel;
    assign sw_mmio_rd  = sw_mmio_sel & ~mem_w;
    assign software_irq = software_pending;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            software_pending <= 1'b0;
        end else begin
            if (mem_w && set_sel && cpu_data2bus[0])
                software_pending <= 1'b1;
            else if (mem_w && clear_sel && cpu_data2bus[0])
                software_pending <= 1'b0;
        end
    end

    always @(*) begin
        case (addr_bus)
            SW_IRQ_SET:    sw_rdata = 32'b0;
            SW_IRQ_CLEAR:  sw_rdata = 32'b0;
            SW_IRQ_STATUS: sw_rdata = {31'b0, software_pending};
            default:       sw_rdata = 32'b0;
        endcase
    end

endmodule