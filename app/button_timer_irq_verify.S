.option norvc

#ifndef TIMER_RELOAD
#define TIMER_RELOAD 781250
#endif

#ifndef MAIN_DELAY
#define MAIN_DELAY 1000000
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
    la   t1, main_count
    sw   t0, 0(t1)
    la   t1, timer_count
    sw   t0, 0(t1)
    la   t1, button_count
    sw   t0, 0(t1)
    la   t1, last_button
    sw   t0, 0(t1)

    li   t1, DISP_ADDR
    sw   t0, 0(t1)
    li   t1, LED_ADDR
    sw   t0, 0(t1)

    li   t0, 0x1f
    li   t1, BTN_IRQ_CLEAR
    sw   t0, 0(t1)
    li   t1, BTN_IRQ_MASK
    sw   t0, 0(t1)

    la   t0, trap_handler
    csrw mtvec, t0

    li   t0, 0x880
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
    la   t0, main_count
    lw   t1, 0(t0)
    addi t1, t1, 1
    sw   t1, 0(t0)

    jal  ra, render_display

    li   t0, MAIN_DELAY
main_delay:
    addi t0, t0, -1
    bne  t0, x0, main_delay
    jal  x0, main_loop

trap_handler:
    addi sp, sp, -32
    sw   ra, 0(sp)
    sw   t0, 4(sp)
    sw   t1, 8(sp)
    sw   t2, 12(sp)
    sw   t3, 16(sp)
    sw   t4, 20(sp)
    sw   t5, 24(sp)
    sw   t6, 28(sp)

    csrr t0, mcause
    li   t1, 0x8000000B
    beq  t0, t1, button_handler
    li   t1, 0x80000007
    beq  t0, t1, timer_handler

    li   t1, 0xEEEE0000
    li   t2, DISP_ADDR
    sw   t1, 0(t2)
    jal  x0, trap_done

timer_handler:
    la   t0, timer_count
    lw   t1, 0(t0)
    addi t1, t1, 1
    sw   t1, 0(t0)
    jal  ra, render_display
    jal  x0, trap_done

button_handler:
    li   t0, BTN_IRQ_PENDING
    lw   t1, 0(t0)
    beq  t1, x0, button_done

    la   t0, last_button
    sw   t1, 0(t0)

    la   t0, button_count
    lw   t2, 0(t0)
    addi t2, t2, 1
    sw   t2, 0(t0)

    li   t0, BTN_IRQ_CLEAR
    sw   t1, 0(t0)

button_done:
    jal  ra, render_display

trap_done:
    lw   ra, 0(sp)
    lw   t0, 4(sp)
    lw   t1, 8(sp)
    lw   t2, 12(sp)
    lw   t3, 16(sp)
    lw   t4, 20(sp)
    lw   t5, 24(sp)
    lw   t6, 28(sp)
    addi sp, sp, 32
    mret

render_display:
    li   t1, 0xA0000000

    la   t0, main_count
    lw   t2, 0(t0)
    andi t2, t2, 0x0f
    slli t2, t2, 24
    or   t1, t1, t2

    la   t0, timer_count
    lw   t2, 0(t0)
    li   t3, 0x00ff
    and  t2, t2, t3
    slli t2, t2, 16
    or   t1, t1, t2

    la   t0, button_count
    lw   t2, 0(t0)
    andi t2, t2, 0x0ff
    slli t2, t2, 8
    or   t1, t1, t2

    la   t0, last_button
    lw   t2, 0(t0)
    andi t2, t2, 0x1f
    or   t1, t1, t2

    li   t0, DISP_ADDR
    sw   t1, 0(t0)

    la   t0, button_count
    lw   t2, 0(t0)
    andi t2, t2, 0x0ff
    slli t2, t2, 8

    la   t0, timer_count
    lw   t3, 0(t0)
    andi t3, t3, 0x0ff
    or   t2, t2, t3

    li   t0, LED_ADDR
    sw   t2, 0(t0)
    ret

.section .bss
.align 2
main_count:
    .word 0
timer_count:
    .word 0
button_count:
    .word 0
last_button:
    .word 0
