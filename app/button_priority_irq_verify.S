.option norvc

#ifndef TIMER_RELOAD
#define TIMER_RELOAD 781250
#endif

.equ DISP_ADDR,       0xE0000000
.equ LED_ADDR,        0xF0000000
.equ TIMER0_RELOAD,   0xF0000100
.equ TIMER_CTRL,      0xF000010C
.equ BTN_IRQ_MASK,    0xF0000200
.equ BTN_IRQ_PENDING, 0xF0000204
.equ BTN_IRQ_CLEAR,   0xF0000208

.section .text.start
.globl _start

_start:
    lui  sp, 0x1

    li   t0, 0
    la   t1, result_code
    sw   t0, 0(t1)
    la   t1, last_button
    sw   t0, 0(t1)

    li   t1, LED_ADDR
    sw   t0, 0(t1)

    li   t0, 0xA1000000
    li   t1, DISP_ADDR
    sw   t0, 0(t1)

    la   t0, trap_handler
    csrw mtvec, t0

    li   t0, 0x880
    csrw mie, t0

    li   t0, 0x1f
    li   t1, BTN_IRQ_CLEAR
    sw   t0, 0(t1)
    li   t1, BTN_IRQ_MASK
    sw   t0, 0(t1)

    li   t0, TIMER_RELOAD
    li   t1, TIMER0_RELOAD
    sw   t0, 0(t1)

    li   t0, 0x2
    li   t1, TIMER_CTRL
    sw   t0, 0(t1)

wait_timer_pending:
    li   t0, 0xA1000000
    li   t1, DISP_ADDR
    sw   t0, 0(t1)
    csrr t2, mip
    andi t2, t2, 0x80
    beq  t2, x0, wait_timer_pending

wait_button_pending:
    li   t0, BTN_IRQ_PENDING
    lw   t1, 0(t0)
    beq  t1, x0, show_wait_button
    jal  x0, both_pending

show_wait_button:
    li   t0, 0xA2000000
    li   t2, DISP_ADDR
    sw   t0, 0(t2)
    jal  x0, wait_button_pending

both_pending:
    la   t0, last_button
    sw   t1, 0(t0)

    li   t0, 0xA3000000
    andi t1, t1, 0x1f
    or   t0, t0, t1
    li   t2, DISP_ADDR
    sw   t0, 0(t2)

    li   t0, 0x8
    csrs mstatus, t0

after_first_irq:
    la   t0, result_code
    lw   t1, 0(t0)
    beq  t1, x0, after_first_irq
    jal  x0, after_first_irq

trap_handler:
    addi sp, sp, -24
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)
    sw   t3, 12(sp)
    sw   t4, 16(sp)
    sw   t5, 20(sp)

    li   t0, 0x80
    csrc mstatus, t0

    csrr t0, mcause
    li   t1, 0x8000000B
    beq  t0, t1, first_button_ok
    li   t1, 0x80000007
    beq  t0, t1, first_timer_fail
    jal  x0, first_unknown_fail

first_button_ok:
    li   t0, BTN_IRQ_PENDING
    lw   t1, 0(t0)
    la   t2, last_button
    sw   t1, 0(t2)
    li   t2, BTN_IRQ_CLEAR
    sw   t1, 0(t2)

    li   t2, 0xB1000000
    andi t1, t1, 0x1f
    or   t2, t2, t1
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    li   t2, 0x0000B001
    li   t3, LED_ADDR
    sw   t2, 0(t3)
    li   t2, 0xB
    la   t3, result_code
    sw   t2, 0(t3)
    jal  x0, trap_done

first_timer_fail:
    la   t0, last_button
    lw   t1, 0(t0)
    li   t2, 0xE7000000
    andi t1, t1, 0x1f
    or   t2, t2, t1
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    li   t2, 0x0000E007
    li   t3, LED_ADDR
    sw   t2, 0(t3)
    li   t2, 0x7
    la   t3, result_code
    sw   t2, 0(t3)
    jal  x0, trap_done

first_unknown_fail:
    li   t2, 0xEEEE0000
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    li   t2, 0x0000EEEE
    li   t3, LED_ADDR
    sw   t2, 0(t3)
    li   t2, 0xE
    la   t3, result_code
    sw   t2, 0(t3)

trap_done:
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    lw   t3, 12(sp)
    lw   t4, 16(sp)
    lw   t5, 20(sp)
    addi sp, sp, 24
    mret

.section .bss
.align 2
result_code:
    .word 0
last_button:
    .word 0
