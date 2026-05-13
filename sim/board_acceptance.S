    .text

    # Basic arithmetic
    addi x1, x0, 10
    addi x2, x0, 3
    add  x3, x1, x2
    sub  x4, x3, x2

    # Word store/load plus byte and halfword sign/zero extension checks
    sw   x3, 0(x0)
    lw   x5, 0(x0)
    addi x5, x5, 1
    addi x6, x0, 14

    addi x9, x0, -1
    sw   x9, 4(x0)
    lb   x10, 4(x0)
    lbu  x11, 4(x0)
    lh   x12, 4(x0)
    lhu  x13, 4(x0)

    # Branches: beq should take, bne should not take
    beq  x5, x6, branch_ok
    addi x15, x0, 99
branch_ok:
    bne  x1, x1, branch_bad
    addi x8, x0, 7
branch_bad:

    # JAL link check
    jal  x7, jal_target
    addi x15, x0, 1
jal_target:
    addi x16, x0, 55

    # Stop here so the machine stays stable in simulation and on board
    jal  x0, 0