.option norvc

#ifndef TIMER_RELOAD
#define TIMER_RELOAD 781250
#endif

.equ DISP_ADDR,     0xE0000000
.equ LED_ADDR,      0xF0000000
.equ TIMER0_RELOAD, 0xF0000100
.equ TIMER_CTRL,    0xF000010C

.section .text.start
.globl _start

_start:
    lui  sp, 0x1

    li   t0, 0
    la   t1, irq_count
    sw   t0, 0(t1)

    li   t1, DISP_ADDR
    sw   t0, 0(t1)

    li   t1, LED_ADDR
    sw   t0, 0(t1)

    la   t0, timer_irq_handler
    csrw mtvec, t0

    li   t0, 0x80
    csrw mie, t0

    li   t0, TIMER_RELOAD
    li   t1, TIMER0_RELOAD
    sw   t0, 0(t1)

    li   t0, 0x2
    li   t1, TIMER_CTRL
    sw   t0, 0(t1)

    li   t0, 0x8
    csrs mstatus, t0

main_loop:
    addi t6, t6, 1
    jal  x0, main_loop

timer_irq_handler:
    addi sp, sp, -32
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)
    sw   t3, 12(sp)
    sw   t4, 16(sp)
    sw   t5, 20(sp)
    sw   t6, 24(sp)

    csrr t0, mcause
    li   t1, 0x80000007
    beq  t0, t1, timer_cause_ok

    li   t2, 0xEEEE0007
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    li   t2, 0x0000EEEE
    li   t3, LED_ADDR
    sw   t2, 0(t3)
    jal  x0, timer_irq_done

timer_cause_ok:
    la   t0, irq_count
    lw   t1, 0(t0)
    addi t1, t1, 1
    sw   t1, 0(t0)

    li   t2, DISP_ADDR
    sw   t1, 0(t2)

    li   t2, LED_ADDR
    sw   t1, 0(t2)

timer_irq_done:
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    lw   t3, 12(sp)
    lw   t4, 16(sp)
    lw   t5, 20(sp)
    lw   t6, 24(sp)
    addi sp, sp, 32
    mret

.section .bss
.align 2
irq_count:
    .word 0
