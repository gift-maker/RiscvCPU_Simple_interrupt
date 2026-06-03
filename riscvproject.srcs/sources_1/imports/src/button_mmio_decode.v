`timescale 1ns/1ps

module button_mmio_decode(
    input         clk,
    input         reset,
    input  [31:0] addr_bus,
    input  [31:0] cpu_data2bus,
    input         mem_w,
    input  [4:0]  btn_pending,

    output        btn_mmio_sel,
    output        btn_mmio_rd,
    output reg [4:0] btn_mask,
    output reg [4:0] btn_clear,
    output reg [31:0] btn_rdata
);

    localparam BTN_IRQ_MASK    = 32'hF000_0200;
    localparam BTN_IRQ_PENDING = 32'hF000_0204;
    localparam BTN_IRQ_CLEAR   = 32'hF000_0208;

    wire mask_sel    = (addr_bus == BTN_IRQ_MASK);
    wire pending_sel = (addr_bus == BTN_IRQ_PENDING);
    wire clear_sel   = (addr_bus == BTN_IRQ_CLEAR);

    assign btn_mmio_sel = mask_sel | pending_sel | clear_sel;
    assign btn_mmio_rd  = btn_mmio_sel & ~mem_w;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            btn_mask <= 5'b0;
            btn_clear <= 5'b0;
        end else begin
            btn_clear <= 5'b0;

            if (mem_w && mask_sel)
                btn_mask <= cpu_data2bus[4:0];

            if (mem_w && clear_sel)
                btn_clear <= cpu_data2bus[4:0];
        end
    end

    always @(*) begin
        case (addr_bus)
            BTN_IRQ_MASK:    btn_rdata = {27'b0, btn_mask};
            BTN_IRQ_PENDING: btn_rdata = {27'b0, btn_pending};
            BTN_IRQ_CLEAR:   btn_rdata = 32'b0;
            default:         btn_rdata = 32'b0;
        endcase
    end

endmodule
