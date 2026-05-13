    .text

    # R-type arithmetic and logic
    addi x1, x0, 10
    addi x2, x0, 3
    add  x3, x1, x2
    sub  x4, x3, x2
    sll  x5, x1, x2
    slt  x6, x2, x1
    sltu x7, x2, x1
    xor  x8, x1, x2
    srl  x9, x5, x2
    addi x10, x0, -1
    sra  x10, x10, x2
    srai x10, x10, 3
    or   x11, x1, x2
    and  x12, x1, x2

    # I-type arithmetic and shift-immediate
    slti  x13, x1, 11
    sltiu x14, x2, 2
    xori  x15, x1, 255
    ori   x16, x1, 48
    andi  x17, x1, 15
    slli  x18, x1, 2
    srli  x19, x5, 1

    # U-type
    lui   x20, 0x12345
    auipc x21, 0

    # Loads and stores
    sw   x3, 0(x0)
    lw   x22, 0(x0)
    addi x0, x0, 0
    addi x0, x0, 0
    lui  x23, 0x00008
    addi x23, x23, -129
    sb   x23, 8(x0)
    addi x0, x0, 0
    sh   x23, 4(x0)
    lb   x24, 4(x0)
    addi x0, x0, 0
    lbu  x25, 4(x0)
    lh   x26, 4(x0)
    addi x0, x0, 0
    lhu  x27, 4(x0)
    addi x0, x0, 0
    addi x0, x0, 0
    addi x26, x23, 0

    # Branches
    beq  x1, x1, beq_taken
    addi x0, x0, 0
beq_taken:
    bne  x1, x1, bne_taken
    addi x0, x0, 0
bne_taken:
    blt  x2, x1, blt_taken
    addi x0, x0, 0
blt_taken:
    bge  x1, x2, bge_taken
    addi x0, x0, 0
bge_taken:
    bltu x2, x1, bltu_taken
    addi x0, x0, 0
bltu_taken:
    bgeu x1, x2, bgeu_taken
    addi x0, x0, 0
bgeu_taken:
    addi x28, x0, 7

    # Jumps
    jal  x29, jalr_func
    addi x0, x0, 0
after_jal:
    addi x30, x0, 55
    jal  x0, 0

jalr_func:
    jalr x31, 0(x29)