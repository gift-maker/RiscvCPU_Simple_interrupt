.option norvc

#ifndef TIMER_RELOAD
#define TIMER_RELOAD 781250
#endif

.equ DISP_ADDR,       0xE0000000
.equ LED_ADDR,        0xF0000000
.equ TIMER0_RELOAD,   0xF0000100
.equ TIMER_CTRL,      0xF000010C

.section .text.start
.globl _start

_start:
    lui  sp, 0x1

    li   t0, 0
    la   t1, display_pattern
    sw   t0, 0(t1)
    la   t1, led_state
    sw   t0, 0(t1)
    li   t1, DISP_ADDR
    sw   t0, 0(t1)
    li   t1, LED_ADDR
    sw   t0, 0(t1)

    la   t0, timer_handler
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
    jal  x0, main_loop

timer_handler:
    addi sp, sp, -32
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)
    sw   t3, 12(sp)
    sw   t4, 16(sp)
    sw   t5, 20(sp)
    sw   t6, 24(sp)

    la   t0, display_pattern
    lw   t1, 0(t0)

    beqz t1, pattern_init
    slli t1, t1, 4
    li   t2, 0x10000000
    bne  t1, t2, pattern_store

pattern_init:
    li   t1, 0x00000001

pattern_store:
    sw   t1, 0(t0)

    la   t2, led_state
    lw   t3, 0(t2)
    xori t3, t3, 1
    sw   t3, 0(t2)

    li   t2, DISP_ADDR
    sw   t1, 0(t2)

    li   t2, LED_ADDR
    sw   t3, 0(t2)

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
display_pattern:
    .word 0
led_state:
    .word 0
