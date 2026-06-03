.option norvc

# Final board-visible interrupt test:
#   1. software interrupt is made pending by MMIO
#   2. timer interrupt is made pending by Counter_x
#   3. button interrupt is made pending by a key press
# Then global MIE is enabled. Expected priority order is:
#   external/button(0xB) -> timer(0x7) -> software(0x3)

#ifndef TIMER_RELOAD
#define TIMER_RELOAD 781250
#endif

#ifndef DISPLAY_HOLD
#define DISPLAY_HOLD 25000000
#endif

#ifndef PASS_DELAY
#define PASS_DELAY 3000000
#endif

#ifndef MAIN_DELAY
#define MAIN_DELAY 3000000
#endif

.equ DISP_ADDR,       0xE0000000
.equ LED_ADDR,        0xF0000000
.equ TIMER0_RELOAD,   0xF0000100
.equ TIMER_CTRL,      0xF000010C
.equ BTN_IRQ_MASK,    0xF0000200
.equ BTN_IRQ_PENDING, 0xF0000204
.equ BTN_IRQ_CLEAR,   0xF0000208
.equ SW_IRQ_SET,      0xF0000400
.equ SW_IRQ_CLEAR,    0xF0000404
.equ MIE_ALL,         0x00000888

.section .text.start
.globl _start

_start:
    lui  sp, 0x1

    li   t0, 0
    la   t1, stage
    sw   t0, 0(t1)
    la   t1, priority_code
    sw   t0, 0(t1)
    la   t1, main_count
    sw   t0, 0(t1)
    la   t1, last_button
    sw   t0, 0(t1)

    li   t1, LED_ADDR
    sw   t0, 0(t1)
    li   t0, 0xA0000000
    li   t1, DISP_ADDR
    sw   t0, 0(t1)

    csrw mstatus, x0
    la   t0, trap_handler
    csrw mtvec, t0

    li   t0, MIE_ALL
    csrw mie, t0

    li   t0, 0x1f
    li   t1, BTN_IRQ_CLEAR
    sw   t0, 0(t1)
    li   t1, BTN_IRQ_MASK
    sw   t0, 0(t1)

    li   t0, 1
    li   t1, SW_IRQ_SET
    sw   t0, 0(t1)

    li   t0, TIMER_RELOAD
    li   t1, TIMER0_RELOAD
    sw   t0, 0(t1)

    li   t0, 0x2
    li   t1, TIMER_CTRL
    sw   t0, 0(t1)

wait_timer_pending:
    li   t2, 0xA1000000
    jal  ra, show_count
    jal  ra, main_delay
    csrr t2, mip
    andi t2, t2, 0x80
    beq  t2, x0, wait_timer_pending

wait_button_pending:
    li   t2, 0xA2000000
    jal  ra, show_count
    jal  ra, main_delay
    li   t0, BTN_IRQ_PENDING
    lw   t2, 0(t0)
    beq  t2, x0, wait_button_pending

    la   t0, last_button
    sw   t2, 0(t0)

    li   t0, 0xA3000B73
    li   t1, DISP_ADDR
    sw   t0, 0(t1)
    li   t2, 0xA3000B73
    jal  ra, show_and_pause

    li   t0, 0x8
    csrs mstatus, t0

wait_all_done:
    la   t0, stage
    lw   t1, 0(t0)
    li   t2, 3
    beq  t1, t2, pass_loop

    li   t2, 0xC0B73000
    jal  ra, show_count
    jal  ra, main_delay
    jal  x0, wait_all_done

pass_loop:
    li   t2, 0xF0B73000
    jal  ra, show_count

    li   t2, 0x0B73
    li   t3, LED_ADDR
    sw   t2, 0(t3)

    jal  ra, pass_delay
    jal  x0, pass_loop

show_count:
    la   t0, main_count
    lw   t1, 0(t0)
    addi t1, t1, 1
    sw   t1, 0(t0)

    li   t3, 0xfff
    and  t1, t1, t3
    or   t2, t2, t1
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    ret

main_delay:
    li   t5, MAIN_DELAY
main_delay_loop:
    addi t5, t5, -1
    bne  t5, x0, main_delay_loop
    ret

pass_delay:
    li   t5, PASS_DELAY
pass_delay_loop:
    addi t5, t5, -1
    bne  t5, x0, pass_delay_loop
    ret

trap_handler:
    addi sp, sp, -36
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
    li   t1, 0x80000003
    beq  t0, t1, software_handler
    li   t2, 0xE000000E
    jal  x0, fail_halt

button_handler:
    la   t0, stage
    lw   t1, 0(t0)
    bne  t1, x0, button_bad_order

    li   t2, BTN_IRQ_PENDING
    lw   t3, 0(t2)
    beq  t3, x0, button_no_pending
    la   t2, last_button
    sw   t3, 0(t2)
    li   t2, BTN_IRQ_CLEAR
    sw   t3, 0(t2)
    li   t2, BTN_IRQ_MASK
    sw   x0, 0(t2)

    la   t2, priority_code
    lw   t4, 0(t2)
    slli t4, t4, 4
    ori  t4, t4, 0xB
    sw   t4, 0(t2)

    li   t1, 1
    sw   t1, 0(t0)

    li   t2, 0xB1000B00
    andi t3, t3, 0x1f
    or   t2, t2, t3
    jal  ra, show_and_pause
    jal  x0, trap_done

button_bad_order:
    li   t2, 0xE000000B
    jal  x0, fail_halt

button_no_pending:
    li   t2, 0xE00000B0
    jal  x0, fail_halt

timer_handler:
    la   t0, stage
    lw   t1, 0(t0)
    li   t3, 1
    bne  t1, t3, timer_bad_order

    li   t3, 0x80
    csrc mie, t3

    la   t2, priority_code
    lw   t4, 0(t2)
    slli t4, t4, 4
    ori  t4, t4, 0x7
    sw   t4, 0(t2)

    li   t1, 2
    sw   t1, 0(t0)

    li   t2, 0xB2000B70
    jal  ra, show_and_pause
    jal  x0, trap_done

timer_bad_order:
    li   t2, 0xE0000007
    jal  x0, fail_halt

software_handler:
    la   t0, stage
    lw   t1, 0(t0)
    li   t3, 2
    bne  t1, t3, software_bad_order

    li   t3, 1
    li   t4, SW_IRQ_CLEAR
    sw   t3, 0(t4)

    li   t3, MIE_ALL
    csrc mie, t3

    la   t2, priority_code
    lw   t4, 0(t2)
    slli t4, t4, 4
    ori  t4, t4, 0x3
    sw   t4, 0(t2)

    li   t1, 3
    sw   t1, 0(t0)

    li   t2, 0xB3000B73
    jal  ra, show_and_pause
    jal  x0, trap_done

software_bad_order:
    li   t2, 0xE0000003
    jal  x0, fail_halt

show_and_pause:
    li   t5, DISP_ADDR
    sw   t2, 0(t5)
    li   t5, LED_ADDR
    sw   t2, 0(t5)
    li   t5, DISPLAY_HOLD
visible_delay:
    addi t5, t5, -1
    bne  t5, x0, visible_delay
    ret

trap_done:
    lw   ra, 0(sp)
    lw   t0, 4(sp)
    lw   t1, 8(sp)
    lw   t2, 12(sp)
    lw   t3, 16(sp)
    lw   t4, 20(sp)
    lw   t5, 24(sp)
    lw   t6, 28(sp)
    addi sp, sp, 36
    mret

fail_halt:
    li   t3, DISP_ADDR
    sw   t2, 0(t3)
    li   t3, LED_ADDR
    sw   t2, 0(t3)
    li   t3, MIE_ALL
    csrc mie, t3
fail_loop:
    jal  x0, fail_loop

.section .bss
.align 2
stage:
    .word 0
priority_code:
    .word 0
main_count:
    .word 0
last_button:
    .word 0
