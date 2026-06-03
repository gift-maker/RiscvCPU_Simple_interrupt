`timescale 1ns/1ps

module irq_sources(
    input         software_irq,
    input         timer_irq,
    input         button_irq,
    output [11:0] irq_pending
);

   assign irq_pending = {
    button_irq,     // bit 11: machine external interrupt
    3'b000,
    timer_irq,      // bit 7: machine timer interrupt
    3'b000,
    software_irq,   // bit 3: machine software interrupt
    3'b000
    };


endmodule
